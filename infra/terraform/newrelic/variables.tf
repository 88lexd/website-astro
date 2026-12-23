variable "alert_email" {
  description = "Email address to receive New Relic alert notifications"
  type        = string
  default     = "alex.dinh@lexdsolutions.com"
}

variable "node_cpu_warning_threshold" {
  description = "Node CPU usage (%) warning threshold (k8s.node.cpu.usage)"
  type        = number
  default     = 80
}

variable "node_cpu_critical_threshold" {
  description = "Node CPU usage (%) critical threshold (k8s.node.cpu.usage)"
  type        = number
  default     = 150
}

variable "node_memory_warning_bytes" {
  description = "Node memory usage (bytes) warning threshold (default: 5.5 GiB)"
  type        = number
  default     = 5905580032
}

variable "node_memory_critical_bytes" {
  description = "Node memory usage (bytes) critical threshold (default: 6.5 GiB)"
  type        = number
  default     = 6979321856
}

variable "pod_cpu_warning_threshold" {
  description = "Pod CPU usage (%) warning threshold (k8s.pod.cpu.usage)"
  type        = number
  default     = 20
}

variable "pod_cpu_critical_threshold" {
  description = "Pod CPU usage (%) critical threshold (k8s.pod.cpu.usage)"
  type        = number
  default     = 35
}

variable "pod_memory_warning_bytes" {
  description = "Pod memory usage (bytes) warning threshold (default: 600 MiB)"
  type        = number
  default     = 629145600
}

variable "pod_memory_critical_bytes" {
  description = "Pod memory usage (bytes) critical threshold (default: 800 MiB)"
  type        = number
  default     = 838860800
}

variable "apiserver_memory_warning_bytes" {
  description = "kube-apiserver pod memory usage (bytes) warning threshold (default: 1.5 GiB)"
  type        = number
  default     = 1610612736
}

variable "apiserver_memory_critical_bytes" {
  description = "kube-apiserver pod memory usage (bytes) critical threshold (default: 2.0 GiB)"
  type        = number
  default     = 2147483648
}

