### Infrastructure as Code: AWS with Terraform & Ansible
This repository contains code and documentation for deploying an Nginx web server on an AWS EC2 instance using Terraform for infrastructure provisioning and Ansible for configuration management.

#### Prerequisites
- An AWS account, preferably a user with the appropriate permissions. generate programatic key for the user to be used with terraform.
- Terraform installed on your local machine.
- Ansible installed on your local machine.
- AWS CLI configured with your gereated credentials for the user account.
#### Repository Structure
- `terraform/`: Contains Terraform configuration files for provisioning AWS resources.
    - `provider`: defining aws provider and user credentials
    - `main.tf`: Main Terraform configuration file.
    - `datasource.tf`: defining ec2 ami to be use.
    - `outputs.tf`: Output definitions.

- `nginx-deploy/`: Contains Ansible playbooks and roles for deploying Nginx
    - `site.yaml`: Main playbook to deploy Nginx.
    - `inventory.ini`: Inventory file defining the target hosts.
    - `roles/nginx/`: Ansible role for Nginx installation and configuration.
        - `tasks/main.yml`: Tasks to install and configure Nginx.
        - `handlers/main.yml`: Handlers for restarting Nginx.
        - `files/`: Directory for static files to be served by Nginx.
        - `templates/`: Directory for Jinja2 templates (if needed).

#### Usage
1. **Provision Infrastructure with Terraform**
    - Navigate to the `terraform/` directory.
    - Initialize Terraform: 
    ```
    terraform init
    ```
    - Review the plan: 
    ```
    terraform plan
    ```
    - Apply the configuration: 
    ```
    terraform apply
    ``` 
    or 
    ```
    terraform apply -auto-approve
    ```
    - Note the public IP address of the created EC2 instance from the output.
2. **Configure Nginx with Ansible**
    - Navigate to the `nginx-deploy/` directory.
    - Update `inventory.ini` with the public IP address of the EC2 instance.
    - Create an ansible role: 
    ```
    ansible-galaxy init roles/nginx
    ```
    - Run the Ansible playbook: 
    ```
    ansible-playbook -i inventory.ini site.yaml
    ```
3. **Access the Nginx Web Server**
    - Open a web browser and navigate to the public IP address of the EC2 instance.
    - You should see the default Nginx welcome page or your custom static content if you added any.
#### Customization
- You can customise the Nginx configuration by modifying the tasks in `roles/nginx/tasks
/main.yml`.
- Add your static files to the `roles/nginx/files/` directory to be served by
Nginx.
#### Cleanup
- To destroy the AWS resources created by Terraform, navigate to the `terraform/` directory and
run: 
```
terraform destroy
```
#### License
This project is licensed under the MIT License. See the `LICENSE` file for details.
#### Contributing
Contributions are welcome! Please open an issue or submit a pull request for any improvements or bug
fixes.