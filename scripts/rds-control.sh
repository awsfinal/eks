#!/bin/bash

# RDS Control Script
# Usage: ./rds-control.sh [start|stop|status]

RDS_IDENTIFIER="eks-dev-cluster-postgres"
REGION="ap-northeast-1"

case "$1" in
    "stop")
        echo "🛑 Stopping RDS instance to save costs..."
        aws rds stop-db-instance \
            --db-instance-identifier $RDS_IDENTIFIER \
            --region $REGION
        echo "✅ RDS stop command sent. It will take a few minutes to complete."
        ;;
    
    "start")
        echo "🚀 Starting RDS instance..."
        aws rds start-db-instance \
            --db-instance-identifier $RDS_IDENTIFIER \
            --region $REGION
        echo "✅ RDS start command sent. It will take a few minutes to complete."
        ;;
    
    "status")
        echo "🔍 Checking RDS instance status..."
        STATUS=$(aws rds describe-db-instances \
            --db-instance-identifier $RDS_IDENTIFIER \
            --region $REGION \
            --query 'DBInstances[0].DBInstanceStatus' \
            --output text)
        
        echo "Current Status: $STATUS"
        echo ""
        case "$STATUS" in
            "available")
                echo "✅ RDS is running (💰 costs are incurring)"
                ENDPOINT=$(aws rds describe-db-instances \
                    --db-instance-identifier $RDS_IDENTIFIER \
                    --region $REGION \
                    --query 'DBInstances[0].Endpoint.Address' \
                    --output text)
                echo "Endpoint: $ENDPOINT:5432"
                ;;
            "stopped")
                echo "🛑 RDS is stopped (💰 costs are minimal)"
                ;;
            "stopping")
                echo "⏳ RDS is stopping..."
                ;;
            "starting")
                echo "⏳ RDS is starting..."
                ;;
            *)
                echo "❓ Unknown status: $STATUS"
                ;;
        esac
        ;;
    
    *)
        echo "Usage: $0 [start|stop|status]"
        echo ""
        echo "Commands:"
        echo "  start  - Start the RDS instance"
        echo "  stop   - Stop the RDS instance to save costs"
        echo "  status - Check current RDS status"
        echo ""
        echo "💡 Tip: Stop RDS when not in use to save costs!"
        exit 1
        ;;
esac
