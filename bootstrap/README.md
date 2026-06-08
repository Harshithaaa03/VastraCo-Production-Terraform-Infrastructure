# Phase 1: Terraform Backend & State Bootstrap

This directory contains the Terraform configuration to bootstrap the remote state S3 bucket and DynamoDB state lock table for the **VastraCo** e-commerce platform.

---

## 1. Architecture Overview

```
                        +----------------------------+
                        |   Terraform Client (CLI)   |
                        +----------------------------+
                                      |
                 +--------------------+--------------------+
                 |                                         |
        State Write/Read                           State Lock/Unlock
                 |                                         |
                 v                                         v
    +--------------------------+              +--------------------------+
    |  Amazon S3 State Bucket  |              |   DynamoDB Locks Table   |
    |  (Encrypted & Versioned) |              |   (Primary Key: LockID)  |
    +--------------------------+              +--------------------------+
```

To establish a production-grade infrastructure deployment workflow, we must avoid local `terraform.tfstate` files which cause concurrency issues, security vulnerabilities, and state loss. 

- **State Storage (S3)**: State files are stored in a secure Amazon S3 bucket. We enforce versioning to allow recovery from accidental state corruption and default server-side encryption (SSE-S3) to protect sensitive variables.
- **State Locking (DynamoDB)**: A DynamoDB table tracks active operations, locking the state when an update is in progress to prevent concurrent execution.

---

## 2. Bootstrapping Deployment Order

Since S3 and DynamoDB are required to store the state of our project, we must run the bootstrap phase **first** using local state. The deployment order is:

1. Navigate to the `bootstrap/` folder.
2. Initialize and run `terraform apply` locally. This creates the remote resources.
3. Once completed, we extract the bucket and DynamoDB table names.
4. We write these names into the root `backend.tf`.
5. Run `terraform init` at the root, which automatically migrates the root configuration state to S3.

---

## 3. Terraform Lifecycle & Commands

### Initializing and Deploying Bootstrap
Run these commands inside the `bootstrap/` folder:

```bash
# Initialize Terraform and download the required AWS provider (~> 6.0)
terraform init

# Validate configuration formatting and syntax validity
terraform fmt -check
terraform validate

# Create an execution plan to verify the resources to be created
terraform plan -out=bootstrap.tfplan

# Apply the plan to provision the state bucket and DynamoDB lock table
terraform apply bootstrap.tfplan
```

### Workspace Commands
Workspaces allow us to isolate states for different environments (e.g. `dev`, `prod`). 

Run these commands in the **root** folder after the backend is initialized:

```bash
# Create and switch to the 'dev' workspace
terraform workspace new dev

# Create and switch to the 'prod' workspace
terraform workspace new prod

# List available workspaces
terraform workspace list

# Switch to the 'dev' workspace
terraform workspace select dev

# Check the current active workspace
terraform workspace show
```

### State Management & Drift Detection

- **Drift Detection**: Drift is when resources are modified outside of Terraform (e.g. AWS console). To check for drift without applying changes:
  ```bash
  terraform plan -refresh-only
  ```
- **Tainting and Replacing Resources**: If a resource is corrupted or needs recreation on next apply:
  ```bash
  terraform apply -replace="aws_dynamodb_table.terraform_locks"
  ```
- **Importing Existing Resources**: To bring an unmanaged resource into Terraform state management:
  ```bash
  terraform import aws_s3_bucket.terraform_state <bucket-name>
  ```
- **State Modifications**: To inspect or safely edit state:
  ```bash
  # List all resources in the state file
  terraform state list

  # Move or rename a resource in the state file
  terraform state mv <old_path> <new_path>

  # Remove a resource from state tracking without destroying it in AWS
  terraform state rm <resource_path>
  ```

---

## 4. DynamoDB Locking Mechanism

Terraform prevents concurrent runs on the same state file using a lease.
1. When a run starts (e.g., `terraform apply`), Terraform creates an item in the DynamoDB table with a primary key attribute named `LockID`.
2. The item contains metadata about the operation (user, hostname, timestamp, plan details).
3. If another team member runs `terraform apply` concurrently, Terraform checks the table, sees the `LockID` exists, and blocks the second execution with an error.
4. When the operation completes, Terraform deletes the `LockID` record.
5. If a command crashes or network connectivity is lost, the lock item may persist in DynamoDB. In this scenario, run:
   ```bash
   terraform force-unlock <lock-id>
   ```

---

## 5. Interview Questions & Answers for Phase 1

### Q1: Why do we separate the bootstrap configuration from the main application infrastructure?
**Answer**: This resolves the "chicken-and-egg" dependency dilemma. The remote state bucket and DynamoDB locking table must exist *before* Terraform can initialize a backend block. Separating the bootstrap code allows us to provision these foundational resources using a local state, write their names into the root `backend.tf` file, and then switch the root project to use S3 remote state.

### Q2: Why is the state S3 bucket public access blocked, and why is versioning enabled?
**Answer**: 
- **Block Public Access**: State files are highly sensitive; they contain the map of all provisioned resources and frequently store database passwords, IAM credentials, and secrets in plain text. Blocking public access prevents data leakage.
- **Versioning**: If a Terraform run corrupts a state file or an administrator accidentally runs a destructive command, versioning enables recovery by reverting the state file in S3 to a previous working version.

### Q3: What is the purpose of the `prevent_destroy = true` lifecycle attribute, and when should it be used?
**Answer**: The `prevent_destroy` meta-argument is a safeguard. If a developer accidentally runs `terraform destroy` or makes a configuration change that requires recreating the S3 bucket, Terraform will reject the execution plan immediately before making any API calls to AWS. This must be used on critical, non-recreatable resources like the state S3 bucket and databases.

### Q4: Explain the difference between `terraform apply -replace` and `terraform taint`.
**Answer**: `terraform taint` is a deprecated approach in Terraform v0.15+ (though still supported). It marks a resource as degraded in the state file, requiring recreation during the next apply. `terraform apply -replace="<resource>"` is the modern, preferred approach; it forces the recreation of a resource immediately during that specific run without mutating the state file beforehand, which is safer for collaborative CI/CD pipelines.

### Q5: How are backend state paths partitioned in AWS S3 when using Terraform Workspaces?
**Answer**: When workspaces are used (e.g., `dev` and `prod`), Terraform automatically appends an environment prefix to the state key path in S3. If the backend key is `terraform.tfstate`, the actual keys inside S3 will be partitioned as:
- `env:/dev/terraform.tfstate`
- `env:/prod/terraform.tfstate`

This keeps environment state files cleanly isolated and prevents overlap.
