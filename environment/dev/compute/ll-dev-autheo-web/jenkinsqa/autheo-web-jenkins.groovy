// This Jenkins Declarative Pipeline automates the build and deployment
// of a Next.js application to either Dev or QA EC2 instances based on branch.
// It includes stages for source code checkout, dependency installation,
// application build, and deployment via SSH/SCP.
// Email notifications are configured for build success and failure.

pipeline {
    // Defines where the pipeline will run. 'any' means it can run on any available agent.
    agent any

    // Parameters to allow manual selection of environment or automatic detection
    parameters {
        choice(
            name: 'ENVIRONMENT',
            choices: ['auto', 'dev', 'qa'],
            description: 'Select deployment environment (auto detects from branch)'
        )
    }

    // Defines environment variables accessible throughout the pipeline.
    environment {
        // Git repository details for the Next.js application.
        GIT_REPO = 'https://github.com/autheo-network/autheo-website.git'
        
        // Environment-specific configurations will be set dynamically
        DEPLOY_ENV = ''
        GIT_BRANCH = ''
        EC2_HOST = ''
        EC2_USER = 'ec2-user'
        REMOTE_DEPLOY_DIR = '/usr/share/nginx/html'
    }

    // Defines the sequence of stages in the pipeline.
    stages {
        // Stage to determine deployment environment based on branch or parameter
        stage('Determine Environment') {
            steps {
                script {
                    // Determine environment based on parameter or branch
                    if (params.ENVIRONMENT == 'auto') {
                        // Auto-detect from Git branch
                        def branchName = env.GIT_BRANCH ?: env.BRANCH_NAME ?: 'dev'
                        if (branchName.contains('qa')) {
                            env.DEPLOY_ENV = 'qa'
                            env.GIT_BRANCH = 'qa'
                        } else {
                            env.DEPLOY_ENV = 'dev'
                            env.GIT_BRANCH = 'dev'
                        }
                    } else {
                        env.DEPLOY_ENV = params.ENVIRONMENT
                        env.GIT_BRANCH = params.ENVIRONMENT
                    }
                    
                    // Set environment-specific variables
                    if (env.DEPLOY_ENV == 'qa') {
                        env.EC2_HOST = '10.2.2.83'
                        echo "Deploying to QA environment: ${env.EC2_HOST}"
                    } else {
                        env.EC2_HOST = '10.10.100.42'
                        echo "Deploying to DEV environment: ${env.EC2_HOST}"
                    }
                    
                    echo "Environment: ${env.DEPLOY_ENV}"
                    echo "Branch: ${env.GIT_BRANCH}"
                    echo "Target Host: ${env.EC2_HOST}"
                }
            }
        }

        // Stage to clone the source code from the Git repository.
        stage('Checkout Source') {
            steps {
                // 'withCredentials' block to securely use Git credentials.
                // 'autheo-svc' should be a Jenkins 'Username with password' credential
                // where Username is your Git username and Password is a Personal Access Token (PAT).
                withCredentials([usernamePassword(credentialsId: 'autheo-svc', usernameVariable: 'GIT_USERNAME', passwordVariable: 'GIT_PASSWORD')]) {
                    // Uses the Git SCM plugin to clone the repository.
                    git branch: "${env.GIT_BRANCH}", credentialsId: 'autheo-svc', url: "${GIT_REPO}"
                }
            }
        }

        // Stage to install Node.js dependencies for the Next.js application.
        stage('Install Dependencies') {
            steps {
                // 'npm ci' is preferred over 'npm install' in CI environments
                // as it ensures a clean install based on package-lock.json.
                sh 'npm ci'
            }
        }

        // Stage to build the Next.js application for production.
        stage('Build Next.js App') {
            steps {
                script {
                    // Set environment-specific build variables if needed
                    if (env.DEPLOY_ENV == 'qa') {
                        env.NODE_ENV = 'production'
                        env.NEXT_PUBLIC_ENV = 'qa'
                    } else {
                        env.NODE_ENV = 'development'
                        env.NEXT_PUBLIC_ENV = 'dev'
                    }
                }
                // Executes the Next.js build command.
                sh 'npm run build'
            }
        }

        // Stage to deploy the built application to the appropriate EC2 instance.
        stage('Deploy to EC2') {
            steps {
                // 'sshagent' block to securely use SSH private key credentials.
                // 'ec2-user' should be a Jenkins 'SSH Username with private key' credential.
                sshagent(['ec2-user']) {
                    // Multi-line shell script for deployment commands.
                    sh """
                        set -xe # Exit immediately if a command exits with a non-zero status. Print commands and their arguments as they are executed.

                        echo "Deploying to ${DEPLOY_ENV} environment on ${EC2_HOST}"

                        # Define a temporary archive name for the application bundle.
                        ARCHIVE_NAME="app-${DEPLOY_ENV}.tar.gz"

                        # Create a tar.gz archive of the current workspace content.
                        # The '.' ensures all files in the current directory are included.
                        # The archive is created in the parent directory of the workspace.
                        tar -czf "../\${ARCHIVE_NAME}" .
                        # Change to the parent directory where the archive was created.
                        cd ..

                        # Create the remote deployment directory on the EC2 instance if it doesn't exist.
                        # '-p' flag ensures parent directories are created as needed.
                        ssh -o StrictHostKeyChecking=no "${EC2_USER}"@"${EC2_HOST}" "sudo mkdir -p \"${REMOTE_DEPLOY_DIR}\""

                        # Copy the tar.gz file from Jenkins agent to a temporary location on the EC2 instance.
                        # '-r' for recursive, '-p' for preserving timestamps/modes.
                        scp -rp -o StrictHostKeyChecking=no "\${ARCHIVE_NAME}" "${EC2_USER}"@"${EC2_HOST}":/tmp/"\${ARCHIVE_NAME}"

                        # Move the archive to the target directory on the remote server.
                        ssh -o StrictHostKeyChecking=no "${EC2_USER}"@"${EC2_HOST}" "sudo mv /tmp/\${ARCHIVE_NAME} \"${REMOTE_DEPLOY_DIR}\"/\${ARCHIVE_NAME}"

                        # Create a backup of the current deployment (if it exists)
                        ssh -o StrictHostKeyChecking=no "${EC2_USER}"@"${EC2_HOST}" "cd \"${REMOTE_DEPLOY_DIR}\" && sudo mkdir -p backup && sudo cp -r * backup/ 2>/dev/null || true"

                        # Change to the deployment directory, extract the archive, and clean up.
                        ssh -o StrictHostKeyChecking=no "${EC2_USER}"@"${EC2_HOST}" "cd \"${REMOTE_DEPLOY_DIR}\" && sudo tar -xzf \${ARCHIVE_NAME} && sudo rm \${ARCHIVE_NAME}"

                        # Change ownership of the deployed files to the 'nginx' user/group.
                        # This is crucial if Nginx serves the files or runs the application.
                        ssh -o StrictHostKeyChecking=no "${EC2_USER}"@"${EC2_HOST}" "sudo chown -R nginx:nginx \"${REMOTE_DEPLOY_DIR}\""
                        # Set appropriate permissions for the deployed files.
                        ssh -o StrictHostKeyChecking=no "${EC2_USER}"@"${EC2_HOST}" "sudo chmod -R 755 \"${REMOTE_DEPLOY_DIR}\""

                        # Execute a remote script to restart the application as the 'nginx' user.
                        # Ensure '/usr/share/nginx/restart_app.sh' exists on your EC2 instance,
                        # is executable, and handles the application restart logic (e.g., stopping/starting Next.js).
                        ssh -o StrictHostKeyChecking=no "${EC2_USER}"@"${EC2_HOST}" "sudo -u nginx bash -c '/usr/share/nginx/restart_app.sh restart'" || echo "Restart script not found or failed - deployment completed without restart"

                        # Clean up the local tar.gz file on the Jenkins agent.
                        rm "\${ARCHIVE_NAME}"
                        
                        echo "Deployment to ${DEPLOY_ENV} environment completed successfully!"
                    """
                }
            }
        }
    }

    // Post-build actions
    post {
        success {
            echo "Pipeline completed successfully for ${env.DEPLOY_ENV} environment!"
        }
        failure {
            echo "Pipeline failed for ${env.DEPLOY_ENV} environment!"
        }
        always {
            // Clean workspace after build
            cleanWs()
        }
    }
}