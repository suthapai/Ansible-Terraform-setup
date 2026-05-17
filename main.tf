# configure aws connection 

provider "aws" {
  region = "ap-south-1"
}

# create inventory file

resource "local_file" "ansible_inventory" {
  content = templatefile("./templates/hosts.tpl",
    {
        keyfile = var.pemfile,
        demoservers = aws_instance.ansible_nodes.*.public_ip  # inplicit dependency(value after node creation),value from one resource depends on another
    }
 
 )
  filename = "./ansible/hosts.cfg"
}

resource "aws_instance" "ansible_controller" {
  ami           = var.amiid
  instance_type = var.type
  key_name = var.pemfile
  associate_public_ip_address = true

  user_data = <<-EOF
      #!/bin/data
      sudo apt update
      sudo apt install ansible -y
      EOF
  depends_on = [ aws_instance.ansible_nodes  ] # explicit dependency( creating ansible controller after the node creation)

  tags = {
    Name = "ANSIBLE-CONTROLLER"
  }
  # copy inventory file from local
  provisioner "file" {
    source = "./ansible/hosts.cfg"
    destination = "home/ubuntu/hosts.cfg"
  }
  # copy file pem file from local if exists
  provisioner "file" {
    source = "./${var.pemfile}.pem"
    destination = "/home/ubuntu/${var.pemfile}.pem"
  }
  provisioner "remote-exec" {
    inline = [ "chmod 400 /home/ubuntu/${var.pemfile}.pem "  ]
    
  }
  connection {
    type = "ssh"
    user = "ubuntu"
    private_key = file("${var.pemfile}.pem")
    host = self.public_ip
  }
}
# vm creation
resource "aws_instance" "ansible_nodes" {
  count = var.servercount
  ami           = var.amiid
  instance_type = var.type
  key_name = var.pemfile
  associate_public_ip_address = true

  user_data = <<-EOF
      #!/bin/data
      sudo apt update
      sudo apt install python3 -y
      EOF
  
    tags = {
    Name = "ANSIBLE TARGET NODES"
  }

}
