variable "ami" {
  type        = string
  default     = "ami-0bce970415466784a"
  description = "Ubuntu AMI ID for eu-west-2 (London) "
}

variable "instance_type" {
  type        = string
  default     = "t3.micro"
  description = "EC2 instance size"

}