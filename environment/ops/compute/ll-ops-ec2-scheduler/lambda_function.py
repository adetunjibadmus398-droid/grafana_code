import json
import boto3
import os
import logging
from typing import List, Dict, Any

# Set up logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)

def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    AWS Lambda handler for starting/stopping EC2 instances and scaling ASGs on schedule
    
    Args:
        event: Event data containing:
               - 'action' ('start' or 'stop')
               - 'schedule_type' ('weekend' or 'weekday_afternoon')
               - optional 'instance_ids' to override environment variables
               - optional 'asg_names' to override environment variables
        context: Lambda context object
        
    Returns:
        Dict containing status and results
    """
    
    # Initialize AWS clients
    ec2_client = boto3.client('ec2')
    asg_client = boto3.client('autoscaling')
    
    try:
        # Get action from event (start or stop)
        action = event.get('action', '').lower()
        if action not in ['start', 'stop']:
            raise ValueError(f"Invalid action: {action}. Must be 'start' or 'stop'")
        
        # Get schedule type from event
        schedule_type = event.get('schedule_type', 'weekend').lower()
        if schedule_type not in ['weekend', 'weekday_afternoon']:
            raise ValueError(f"Invalid schedule_type: {schedule_type}. Must be 'weekend' or 'weekday_afternoon'")
        
        # Get instance IDs and ASG names for this schedule
        instance_ids = get_instance_ids_for_schedule(event, schedule_type)
        asg_names = get_asg_names_for_schedule(event, schedule_type)
        
        logger.info(f"Processing {action} action for {schedule_type} schedule")
        logger.info(f"Instance IDs: {instance_ids}")
        logger.info(f"ASG Names: {asg_names}")
        
        # Results tracking
        results = {
            'ec2_results': {'processed_instances': [], 'skipped_instances': [], 'failed_instances': []},
            'asg_results': {'processed_asgs': [], 'skipped_asgs': [], 'failed_asgs': []}
        }
        
        # Process EC2 instances if any
        if instance_ids:
            valid_instances = validate_instances(ec2_client, instance_ids)
            if valid_instances:
                if action == 'stop':
                    results['ec2_results'] = stop_instances(ec2_client, valid_instances)
                else:  # start
                    results['ec2_results'] = start_instances(ec2_client, valid_instances)
        
        # Process ASGs if any
        if asg_names:
            if action == 'stop':
                results['asg_results'] = scale_down_asgs(asg_client, asg_names)
            else:  # start
                results['asg_results'] = scale_up_asgs(asg_client, asg_names)
        
        # If no instances or ASGs provided
        if not instance_ids and not asg_names:
            logger.warning(f"No instance IDs or ASG names provided for {schedule_type} schedule")
            return {
                'statusCode': 200,
                'body': json.dumps({
                    'message': f'No instance IDs or ASG names provided for {schedule_type} schedule',
                    'action': action,
                    'schedule_type': schedule_type,
                    'results': results
                })
            }
        
        logger.info(f"Action completed: {results}")
        
        return {
            'statusCode': 200,
            'body': json.dumps({
                'message': f'Successfully processed {action} action for {schedule_type} schedule',
                'action': action,
                'schedule_type': schedule_type,
                'ec2_instances_processed': results['ec2_results']['processed_instances'],
                'ec2_instances_skipped': results['ec2_results']['skipped_instances'],
                'ec2_instances_failed': results['ec2_results']['failed_instances'],
                'asgs_processed': results['asg_results']['processed_asgs'],
                'asgs_skipped': results['asg_results']['skipped_asgs'],
                'asgs_failed': results['asg_results']['failed_asgs']
            })
        }
        
    except Exception as e:
        logger.error(f"Error processing {action} action for {schedule_type} schedule: {str(e)}")
        return {
            'statusCode': 500,
            'body': json.dumps({
                'error': str(e),
                'action': action,
                'schedule_type': schedule_type
            })
        }

def get_instance_ids_for_schedule(event: Dict[str, Any], schedule_type: str) -> List[str]:
    """Get instance IDs for the specified schedule type"""
    instance_ids = []
    
    if 'instance_ids' in event:
        return event['instance_ids']
    
    if schedule_type == 'weekend':
        env_var = 'WEEKEND_INSTANCE_IDS'
    else:  # weekday_afternoon
        env_var = 'WEEKDAY_AFTERNOON_INSTANCE_IDS'
    
    env_instance_ids = os.environ.get(env_var)
    if env_instance_ids:
        try:
            instance_ids = json.loads(env_instance_ids)
        except json.JSONDecodeError:
            logger.error(f"Failed to parse {env_var} environment variable: {env_instance_ids}")
    
    return instance_ids

def get_asg_names_for_schedule(event: Dict[str, Any], schedule_type: str) -> List[str]:
    """Get ASG names for the specified schedule type"""
    asg_names = []
    
    if 'asg_names' in event:
        return event['asg_names']
    
    if schedule_type == 'weekend':
        env_var = 'WEEKEND_ASG_NAMES'
    else:  # weekday_afternoon
        env_var = 'WEEKDAY_AFTERNOON_ASG_NAMES'
    
    env_asg_names = os.environ.get(env_var)
    if env_asg_names:
        try:
            asg_names = json.loads(env_asg_names)
        except json.JSONDecodeError:
            logger.error(f"Failed to parse {env_var} environment variable: {env_asg_names}")
    
    return asg_names

def scale_down_asgs(asg_client: boto3.client, asg_names: List[str]) -> Dict[str, List]:
    """Scale down ASGs to 0 capacity"""
    processed = []
    skipped = []
    failed = []
    
    for asg_name in asg_names:
        try:
            # Get current ASG details
            response = asg_client.describe_auto_scaling_groups(
                AutoScalingGroupNames=[asg_name]
            )
            
            if not response['AutoScalingGroups']:
                failed.append(f"{asg_name} - ASG not found")
                continue
            
            asg = response['AutoScalingGroups'][0]
            current_desired = asg['DesiredCapacity']
            current_min = asg['MinSize']
            
            if current_desired == 0:
                skipped.append(f"{asg_name} - already scaled to 0")
                logger.info(f"ASG {asg_name} already scaled to 0")
                continue
            
            # Store original values in tags for later restoration
            asg_client.create_or_update_tags(
                Tags=[
                    {
                        'ResourceId': asg_name,
                        'ResourceType': 'auto-scaling-group',
                        'Key': 'OriginalMinSize',
                        'Value': str(current_min),
                        'PropagateAtLaunch': False
                    },
                    {
                        'ResourceId': asg_name,
                        'ResourceType': 'auto-scaling-group', 
                        'Key': 'OriginalDesiredCapacity',
                        'Value': str(current_desired),
                        'PropagateAtLaunch': False
                    }
                ]
            )
            
            # Scale down to 0
            asg_client.update_auto_scaling_group(
                AutoScalingGroupName=asg_name,
                MinSize=0,
                DesiredCapacity=0
            )
            
            processed.append(f"{asg_name} - scaled from {current_desired} to 0")
            logger.info(f"Scaled down ASG {asg_name}: {current_desired} -> 0")
            
        except Exception as e:
            error_msg = f"{asg_name} - error: {str(e)}"
            failed.append(error_msg)
            logger.error(f"Error scaling down ASG {asg_name}: {str(e)}")
    
    return {'processed_asgs': processed, 'skipped_asgs': skipped, 'failed_asgs': failed}

def scale_up_asgs(asg_client: boto3.client, asg_names: List[str]) -> Dict[str, List]:
    """Scale up ASGs to their original capacity"""
    processed = []
    skipped = []
    failed = []
    
    for asg_name in asg_names:
        try:
            # Get current ASG details and tags
            response = asg_client.describe_auto_scaling_groups(
                AutoScalingGroupNames=[asg_name]
            )
            
            if not response['AutoScalingGroups']:
                failed.append(f"{asg_name} - ASG not found")
                continue
            
            asg = response['AutoScalingGroups'][0]
            current_desired = asg['DesiredCapacity']
            
            # Look for original capacity in tags
            original_min = None
            original_desired = None
            
            for tag in asg.get('Tags', []):
                if tag['Key'] == 'OriginalMinSize':
                    original_min = int(tag['Value'])
                elif tag['Key'] == 'OriginalDesiredCapacity':
                    original_desired = int(tag['Value'])
            
            # Use defaults if tags not found
            if original_min is None:
                original_min = 2  # Your ASG default
            if original_desired is None:
                original_desired = 2  # Your ASG default
            
            if current_desired == original_desired:
                skipped.append(f"{asg_name} - already at desired capacity {original_desired}")
                logger.info(f"ASG {asg_name} already at desired capacity {original_desired}")
                continue
            
            # Scale up to original capacity
            asg_client.update_auto_scaling_group(
                AutoScalingGroupName=asg_name,
                MinSize=original_min,
                DesiredCapacity=original_desired
            )
            
            processed.append(f"{asg_name} - scaled from {current_desired} to {original_desired}")
            logger.info(f"Scaled up ASG {asg_name}: {current_desired} -> {original_desired}")
            
        except Exception as e:
            error_msg = f"{asg_name} - error: {str(e)}"
            failed.append(error_msg)
            logger.error(f"Error scaling up ASG {asg_name}: {str(e)}")
    
    return {'processed_asgs': processed, 'skipped_asgs': skipped, 'failed_asgs': failed}

# Keep existing EC2 functions
def validate_instances(ec2_client: boto3.client, instance_ids: List[str]) -> List[Dict[str, str]]:
    """Validate instance IDs and return instance details"""
    try:
        response = ec2_client.describe_instances(InstanceIds=instance_ids)
        valid_instances = []
        
        for reservation in response['Reservations']:
            for instance in reservation['Instances']:
                valid_instances.append({
                    'id': instance['InstanceId'],
                    'state': instance['State']['Name'],
                    'name': get_instance_name(instance)
                })
        
        logger.info(f"Found {len(valid_instances)} valid instances")
        return valid_instances
        
    except ec2_client.exceptions.ClientError as e:
        if e.response['Error']['Code'] == 'InvalidInstanceID.NotFound':
            logger.error(f"One or more instance IDs not found: {instance_ids}")
            return []
        else:
            raise

def get_instance_name(instance: Dict) -> str:
    """Get instance name from tags"""
    tags = instance.get('Tags', [])
    for tag in tags:
        if tag['Key'] == 'Name':
            return tag['Value']
    return 'No Name'

def stop_instances(ec2_client: boto3.client, instances: List[Dict[str, str]]) -> Dict[str, List]:
    """Stop EC2 instances"""
    processed = []
    skipped = []
    failed = []
    
    stoppable_instances = [
        inst for inst in instances 
        if inst['state'] in ['running', 'pending']
    ]
    
    if not stoppable_instances:
        logger.info("No instances in running/pending state to stop")
        skipped = [f"{inst['id']} ({inst['name']}) - already {inst['state']}" for inst in instances]
        return {'processed_instances': processed, 'skipped_instances': skipped, 'failed_instances': failed}
    
    try:
        instance_ids_to_stop = [inst['id'] for inst in stoppable_instances]
        response = ec2_client.stop_instances(InstanceIds=instance_ids_to_stop)
        
        for instance_data in response['StoppingInstances']:
            instance_id = instance_data['InstanceId']
            instance_name = next((inst['name'] for inst in stoppable_instances if inst['id'] == instance_id), 'Unknown')
            current_state = instance_data['CurrentState']['Name']
            previous_state = instance_data['PreviousState']['Name']
            
            processed.append(f"{instance_id} ({instance_name}) - {previous_state} -> {current_state}")
            logger.info(f"Stopping instance {instance_id} ({instance_name}): {previous_state} -> {current_state}")
        
        for inst in instances:
            if inst not in stoppable_instances:
                skipped.append(f"{inst['id']} ({inst['name']}) - already {inst['state']}")
        
    except Exception as e:
        logger.error(f"Error stopping instances: {str(e)}")
        failed = [f"{inst['id']} ({inst['name']}) - error: {str(e)}" for inst in stoppable_instances]
    
    return {'processed_instances': processed, 'skipped_instances': skipped, 'failed_instances': failed}

def start_instances(ec2_client: boto3.client, instances: List[Dict[str, str]]) -> Dict[str, List]:
    """Start EC2 instances"""
    processed = []
    skipped = []
    failed = []
    
    startable_instances = [
        inst for inst in instances 
        if inst['state'] in ['stopped', 'stopping']
    ]
    
    if not startable_instances:
        logger.info("No instances in stopped/stopping state to start")
        skipped = [f"{inst['id']} ({inst['name']}) - already {inst['state']}" for inst in instances]
        return {'processed_instances': processed, 'skipped_instances': skipped, 'failed_instances': failed}
    
    try:
        instance_ids_to_start = [inst['id'] for inst in startable_instances]
        response = ec2_client.start_instances(InstanceIds=instance_ids_to_start)
        
        for instance_data in response['StartingInstances']:
            instance_id = instance_data['InstanceId']
            instance_name = next((inst['name'] for inst in startable_instances if inst['id'] == instance_id), 'Unknown')
            current_state = instance_data['CurrentState']['Name']
            previous_state = instance_data['PreviousState']['Name']
            
            processed.append(f"{instance_id} ({instance_name}) - {previous_state} -> {current_state}")
            logger.info(f"Starting instance {instance_id} ({instance_name}): {previous_state} -> {current_state}")
        
        for inst in instances:
            if inst not in startable_instances:
                skipped.append(f"{inst['id']} ({inst['name']}) - already {inst['state']}")
        
    except Exception as e:
        logger.error(f"Error starting instances: {str(e)}")
        failed = [f"{inst['id']} ({inst['name']}) - error: {str(e)}" for inst in startable_instances]
    
    return {'processed_instances': processed, 'skipped_instances': skipped, 'failed_instances': failed}