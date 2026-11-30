/*
Copyright 2024 The kcp Authors.

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
*/

package v1alpha1

import (
	corev1 "k8s.io/api/core/v1"
	metav1 "k8s.io/apimachinery/pkg/apis/meta/v1"
)

// CacheServerSpec defines the desired state of CacheServer.
// +kubebuilder:validation:XValidation:rule="!has(self.replicas) || self.replicas <= 1 || has(self.etcd)",message="etcd must be specified when replicas > 1"
type CacheServerSpec struct {
	// ClusterDomain is the DNS domain for services in the cluster. Defaults to "cluster.local" if not set.
	// +optional
	ClusterDomain string `json:"clusterDomain,omitempty"`

	// Optional: Image overwrites the container image used to deploy the cache server.
	Image *ImageSpec `json:"image,omitempty"`

	// Optional: Replicas configures the replica count for the cache-server Deployment.
	// With an embedded etcd, the replica count defafults to one, and users are not allowed
	// to set the replica count to more than one.
	// With an external etcd, the replica count defaults to two.
	Replicas *int32 `json:"replicas,omitempty"`

	// Optional: Logging configures the logging settings for the cache server.
	Logging *LoggingSpec `json:"logging,omitempty"`

	// Certificates configures how the operator should create the kcp root CA, from which it will
	// then create all other sub CAs and leaf certificates.
	Certificates Certificates `json:"certificates"`

	// CertificateTemplates allows to customize the properties on the generated
	// certificates for this cache server.
	CertificateTemplates CertificateTemplateMap `json:"certificateTemplates,omitempty"`

	// Optional: ServiceTemplate configures the Kubernetes Service created for this cache server.
	ServiceTemplate *ServiceTemplate `json:"serviceTemplate,omitempty"`

	// Optional: DeploymentTemplate configures the Kubernetes Deployment created for this cache server.
	DeploymentTemplate *DeploymentTemplate `json:"deploymentTemplate,omitempty"`

	// Optional: Etcd configures an external etcd connection for this cache server.
	// If not provided, an embedded etcd is used.
	Etcd *EtcdConfig `json:"etcd,omitempty"`

	// Optional: ExtraArgs defines additional command line arguments to pass to the cache server container.
	ExtraArgs []string `json:"extraArgs,omitempty"`

	// Optional: ExtraVolumes defines additional volumes that should be added to the cache server Pod.
	//
	// +optional
	// +listType=map
	// +listMapKey=name
	ExtraVolumes []corev1.Volume `json:"extraVolumes,omitempty"`

	// Optional: ExtraVolumeMounts defines additional volume mounts that should be added to the
	// cache server container. Each entry's `name` must match the `name` of a volume defined in
	// ExtraVolumes (or one of the volumes the operator manages).
	//
	// +optional
	// +listType=map
	// +listMapKey=name
	ExtraVolumeMounts []corev1.VolumeMount `json:"extraVolumeMounts,omitempty"`

	// Optional: PodSecurityContext allows configuring securityContext for the overall cacheserver pod
	PodSecurityContext *corev1.PodSecurityContext `json:"podSecurityContext,omitempty"`

	// Optional: SecurityContext allows configuring securityContext for cacheserver containers.
	// It overrides PodSecurityContext. When set, it completely replaces the default
	// securityContext of every container; it is not merged with it, so any field left
	// unset here (e.g. capabilities, readOnlyRootFilesystem, seccompProfile) is not
	// inherited from the defaults.
	SecurityContext *corev1.SecurityContext `json:"securityContext,omitempty"`
}

// CacheServerStatus defines the observed state of CacheServer
type CacheServerStatus struct {
	// INSERT ADDITIONAL STATUS FIELD - define observed state of cluster
	// Important: Run "make" to regenerate code after modifying this file
}

// +genclient
// +kubebuilder:object:root=true
// +kubebuilder:subresource:status

// CacheServer is the Schema for the cacheservers API
type CacheServer struct {
	metav1.TypeMeta   `json:",inline"`
	metav1.ObjectMeta `json:"metadata,omitempty"`

	Spec   CacheServerSpec   `json:"spec,omitempty"`
	Status CacheServerStatus `json:"status,omitempty"`
}

// +kubebuilder:object:root=true

// CacheServerList contains a list of CacheServer
type CacheServerList struct {
	metav1.TypeMeta `json:",inline"`
	metav1.ListMeta `json:"metadata,omitempty"`
	Items           []CacheServer `json:"items"`
}
