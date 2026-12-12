# gromo-base-chart
helm base chart for application deployment on eks

## SpotSmart on EKS

Install the chart permissions and upgrade the cluster agent before enabling the new drain approval check on the API. The agent supplies a fresh placement report for its registered cluster. Older agents cannot produce this report and their new drain proposals will be held. The agent uses the Kubernetes eviction subresource and respects PodDisruptionBudgets.

Grant the cluster agent role (commonly `PSAUXAIAgentRole`) EKS node group discovery with `eks:ListNodegroups` and `eks:DescribeNodegroup`. For EC2 inventory it uses `ec2:DescribeInstances`, `ec2:DescribeInstanceTypes`, `ec2:DescribeInstanceTypeOfferings`, `ec2:DescribeLaunchTemplateVersions`, `ec2:DescribeSubnets`, and `ec2:DescribeSecurityGroups`. Reclaim monitoring also reads `ec2:DescribeSpotInstanceRequests`, `ec2:DescribeSpotPriceHistory`, and `ec2:DescribeAvailabilityZones`. AWS discovery actions that require a wildcard resource can use `Resource: "*"`. The service account needs the role through its existing IRSA or EKS Pod Identity association.

The role assumed for the onboarded datacenter (commonly `PSAUXAIReadOnlyRole`) needs `eks:ListNodegroups`, `eks:DescribeNodegroup`, `eks:ListUpdates`, `eks:DescribeUpdate`, `ec2:DescribeTags`, `ec2:DescribeInstances`, `ec2:DescribeInstanceTypes`, `ec2:DescribeLaunchTemplateVersions`, `ec2:DescribeSpotInstanceRequests`, `autoscaling:DescribeAutoScalingGroups`, `autoscaling:DescribeScalingActivities`, and `cloudtrail:LookupEvents` for discovery and launch attribution. Recovery writes require `eks:UpdateNodegroupConfig` on the eligible managed groups. Targeted cleanup requires `autoscaling:TerminateInstanceInAutoScalingGroup` on their backing ASGs. Keep the existing trust for the PSAUX server to assume the datacenter role. Use region/account and group or tag scope appropriate to the enrollment. A read-only AWS policy alone cannot perform recovery.

Apply agent API migrations and set the registered agent’s `managed_fallback_region` to its AWS region to enable Karpenter reclaim recovery. Set `SPOT_AUTOSCALER_INVENTORY_ENABLED=true` in the EKS agent environment so it reports current Cluster Autoscaler ownership and observes attributed fallback nodes reaching Ready. Maintain a current Cluster Autoscaler inventory and a matching EKS managed On-Demand group with scaling headroom outside Cluster Autoscaler ownership. A Spot-capable NodePool may allow both purchase options. The group and NodePool names come from cluster inventory. If the loss is tied to an availability zone, use a fallback group that can launch in that zone exclusively. A group spanning multiple zones can qualify when recent workload observations prove zone-independent placement.

After an interruption, the EKS update ID identifies the scale request. The worker records the attributed EC2 instance in `cleanup_target`. The agent records the Kubernetes node UID and its first observed Ready time in `fallback_ready`.

## Managed On-Demand drains

The continuously running Deployment owns reconciliation and deadline handling. CronJob and ScaledJob installs support only disabled mode. Use `managedDrain.mode: observe` for eligibility reporting and `enforce` for execution on a compatible agent and API. The default is `disabled`. All participating installations on the same physical cluster must use the same `managedDrain.leaseName` and `managedDrain.leaseNamespace`. The namespace defaults to the Helm release namespace. Designate one installation to create the shared object, and set `managedDrain.createLease: false` on other installations. Release the active claim and stop enforcing before removing its Lease.

The agent needs read-only EC2 discovery actions `ec2:DescribeInstances` and `ec2:DescribeSecurityGroups` in the configured AWS region, in addition to its existing EKS, EC2 and Auto Scaling inventory reads. Apply these to the agent workload identity through the installation's IAM policy. The Kubernetes role grants PDB and storage discovery when this feature is enabled. Only the named Lease can be updated.

Installations using CloudFormation can apply `aws/managed-drain-discovery.yaml` in the cluster region with the existing `AgentRoleName`. Each stack owns a separate read-only inline policy.
