#!/bin/bash
#Restart_app script shout le place in /usr/share/nginx dir
APP_DIR="/usr/share/nginx/html/"
LOG_FILE="/var/log/autheo/out.log" # Make sure this directory exists and is writable
PORT=80
PROCESS_NAME="npm run prod" # Adjust if your process name appears differently in ps aux

# Function to get PID
get_pid() {
    # Find the main process, avoiding the grep command itself
    # Use -f to match the full command line if needed
    pid=$(ps aux | grep "$PROCESS_NAME" | grep -v "grep" | awk '{print $2}')
    echo "$pid"
}

# Function to stop the application
stop_app() {
    pid=$(get_pid)
    if [ -n "$pid" ]; then # Check if PID is not empty
        echo "Stopping process with PID: $pid"
        kill "$pid" # Send SIGTERM for graceful shutdown
        sleep 5 # Give it some time to shut down
        # Check if process is still running after SIGTERM
        if kill -0 "$pid" > /dev/null 2>&1; then
            echo "Process $pid is still running. Force killing..."
            kill -9 "$pid" # Force kill if still running
        fi
        echo "Application stopped."
    else
        echo "Application not running."
    fi
}

# Function to start the application
start_app() {
    pid=$(get_pid)
    if [ -z "$pid" ]; then # Check if PID is empty (app not running)
        echo "Starting application..."
        cd "$APP_DIR" || { echo "Error: Could not change to $APP_DIR"; exit 1; }
        nohup npm run dev -- -p "$PORT" >> "$LOG_FILE" 2>&1 &
        echo "Application started in background."
    else
        echo "Application is already running with PID: $pid"
    fi
}

# Function to restart the application
restart_app() {
    stop_app
    start_app
}

# Function to check status
status_app() {
    pid=$(get_pid)
    if [ -n "$pid" ]; then
        echo "Application is running with PID: $pid"
    else
        echo "Application is not running."
    fi
}

# Main script logic using case statement
case "$1" in
    start)
        start_app
        ;;
    stop)
        stop_app
        ;;
    restart)
        restart_app
        ;;
    status)
        status_app
        ;;
    *)
        echo "Usage: $0 {start|stop|restart|status}"
        exit 1
        ;;
esac

exit 0
