pipeline {
    agent any

    environment {
        GIT_REPO = 'https://github.com/autheo-network/autheo-website.git'
        EC2_USER = 'ec2-user'
        REMOTE_DEPLOY_DIR = '/usr/share/nginx/html'
    }

    stages {
        stage('Initialize & Checkout') {
            steps {
                script {
                    echo "=== DEPLOYMENT PIPELINE START ==="
                    echo "Build Number: ${env.BUILD_NUMBER}"
                    
                    // Determine environment based on trigger or default to dev
                    def branchHint = env.BRANCH_NAME ?: 'dev'
                    def targetBranch = 'dev'
                    def deployEnv = 'dev'
                    def targetHost = '10.10.100.42'
                    
                    // Check if this looks like a QA trigger
                    if (branchHint.toLowerCase().contains('qa')) {
                        targetBranch = 'qa'
                        deployEnv = 'qa'
                        targetHost = '10.2.2.83'
                    }
                    
                    echo "Branch detection:"
                    echo "- Branch hint: ${branchHint}"
                    echo "- Target branch: ${targetBranch}"
                    echo "- Environment: ${deployEnv}" 
                    echo "- Target host: ${targetHost}"
                    echo "==============================="
                    
                    // Store in pipeline properties for use in other stages
                    currentBuild.description = "Deploying ${deployEnv} to ${targetHost}"
                    env.CURRENT_BRANCH = targetBranch
                    env.CURRENT_ENV = deployEnv
                    env.CURRENT_HOST = targetHost
                    
                    // Checkout code
                    echo "Checking out ${targetBranch} branch..."
                    withCredentials([usernamePassword(credentialsId: 'autheo-svc', usernameVariable: 'GIT_USERNAME', passwordVariable: 'GIT_PASSWORD')]) {
                        git branch: targetBranch, credentialsId: 'autheo-svc', url: "${GIT_REPO}"
                    }
                    
                    // After checkout, verify the actual branch and re-evaluate if needed
                    def actualBranch = env.GIT_BRANCH ?: env.BRANCH_NAME ?: targetBranch
                    echo "Post-checkout verification:"
                    echo "- Actual Git branch: ${actualBranch}"
                    
                    // Final environment check based on actual branch
                    if (actualBranch.toLowerCase().contains('qa') && deployEnv != 'qa') {
                        deployEnv = 'qa'
                        targetHost = '10.2.2.83'
                        env.CURRENT_ENV = deployEnv
                        env.CURRENT_HOST = targetHost
                        echo "- Updated to QA based on actual branch"
                    }
                    
                    echo "Final configuration: ${deployEnv} -> ${targetHost}"
                }
            }
        }

        stage('Install Dependencies') {
            steps {
                echo "Installing Node.js dependencies..."
                sh 'npm ci'
            }
        }

        stage('Build Application') {
            steps {
                script {
                    echo "Building Next.js application for ${env.CURRENT_ENV} environment"
                    
                    // Set build environment variables
                    def buildEnvVars = [
                        "NODE_ENV=production",
                        "NEXT_PUBLIC_ENV=${env.CURRENT_ENV}",
                        "NEXT_PUBLIC_SCRIPT_URL=https://script.google.com/macros/s/AKfycbwqEsbJJd7btSR532IJPZZ97xneV0afsU-qiRb6oqal_YtQpMNj6fF-7hwiPFWt3MAyAw/exec"
                    ]
                    
                    echo "Build environment variables:"
                    buildEnvVars.each { echo "  ${it}" }
                    
                    withEnv(buildEnvVars) {
                        sh 'npm run build'
                    }
                    echo "Build completed successfully"
                }
            }
        }

        stage('Deploy to EC2') {
            steps {
                script {
                    def deployEnv = env.CURRENT_ENV
                    def targetHost = env.CURRENT_HOST
                    
                    echo "=== DEPLOYMENT SUMMARY ==="
                    echo "Environment: ${deployEnv}"
                    echo "Target Host: ${targetHost}"
                    echo "Remote Directory: ${REMOTE_DEPLOY_DIR}"
                    echo "=========================="
                    
                    sshagent(['ec2-user']) {
                        sh """
                            set -xe
                            
                            echo "Starting deployment to ${deployEnv} environment (${targetHost})"
                            
                            # Create timestamped archive
                            ARCHIVE_NAME="app-${deployEnv}-\$(date +%Y%m%d-%H%M%S).tar.gz"
                            echo "Creating archive: \${ARCHIVE_NAME}"
                            
                            # Create archive
                            tar -czf "../\${ARCHIVE_NAME}" .
                            cd ..
                            
                            # Deploy to EC2
                            echo "Creating remote directory..."
                            ssh -o StrictHostKeyChecking=no ${EC2_USER}@${targetHost} "sudo mkdir -p ${REMOTE_DEPLOY_DIR}"
                            
                            echo "Copying archive..."
                            scp -o StrictHostKeyChecking=no "\${ARCHIVE_NAME}" ${EC2_USER}@${targetHost}:/tmp/
                            
                            echo "Extracting on remote..."
                            ssh -o StrictHostKeyChecking=no ${EC2_USER}@${targetHost} "
                                sudo mv /tmp/\${ARCHIVE_NAME} ${REMOTE_DEPLOY_DIR}/
                                cd ${REMOTE_DEPLOY_DIR}
                                sudo mkdir -p backup
                                sudo cp -r * backup/ 2>/dev/null || true
                                sudo tar -xzf \${ARCHIVE_NAME}
                                sudo rm \${ARCHIVE_NAME}
                                sudo chown -R nginx:nginx ${REMOTE_DEPLOY_DIR}
                                sudo chmod -R 755 ${REMOTE_DEPLOY_DIR}
                            "
                            
                            echo "Restarting application..."
                            ssh -o StrictHostKeyChecking=no ${EC2_USER}@${targetHost} "sudo -u nginx bash -c '/usr/share/nginx/restart_app.sh restart'" || echo "Restart script not found"
                            
                            rm "\${ARCHIVE_NAME}"
                            echo "Deployment to ${deployEnv} completed successfully!"
                        """
                    }
                }
            }
        }
    }

    post {
        success {
            script {
                def deployEnv = env.CURRENT_ENV ?: 'dev'
                echo "Pipeline completed successfully for ${deployEnv} environment!"
            }
        }
        failure {
            script {
                def deployEnv = env.CURRENT_ENV ?: 'unknown'
                echo "Pipeline failed for ${deployEnv} environment!"
            }
        }
        always {
            cleanWs()
        }
    }
}