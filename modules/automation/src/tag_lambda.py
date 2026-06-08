import boto3
import os
import logging

logger = logging.getLogger()
logger.setLevel(logging.INFO)

ec2 = boto3.client('ec2')

def lambda_handler(event, context):
    """
    Triggered by EventBridge when an EC2 instance enters 'running' state.
    Checks if required tags are present. If missing, applies them.
    """
    logger.info(f"Received event: {event}")
    
    try:
        instance_id = event['detail']['instance-id']
        logger.info(f"Checking tags for instance: {instance_id}")
        
        response = ec2.describe_instances(InstanceIds=[instance_id])
        instance = response['Reservations'][0]['Instances'][0]
        
        existing_tags = {tag['Key']: tag['Value'] for tag in instance.get('Tags', [])}
        
        required_tags = {
            'Project': os.environ.get('TAG_PROJECT', 'VastraCo'),
            'Environment': os.environ.get('TAG_ENVIRONMENT', 'default'),
            'Owner': os.environ.get('TAG_OWNER', 'Harshitha'),
            'ManagedBy': os.environ.get('TAG_MANAGED_BY', 'Terraform')
        }
        
        tags_to_apply = []
        for key, expected_value in required_tags.items():
            if key not in existing_tags:
                logger.info(f"Tag {key} missing. Adding to apply list.")
                tags_to_apply.append({'Key': key, 'Value': expected_value})
                
        if tags_to_apply:
            logger.info(f"Applying tags: {tags_to_apply}")
            ec2.create_tags(Resources=[instance_id], Tags=tags_to_apply)
            logger.info("Successfully applied tags.")
        else:
            logger.info("All required tags are already present.")
            
        return {"status": "success", "instance_id": instance_id}
        
    except Exception as e:
        logger.error(f"Error processing event: {str(e)}")
        raise e
