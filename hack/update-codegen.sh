#!/usr/bin/env bash

# Copyright 2025 The kcp Authors.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

set -euo pipefail

cd $(dirname $0)/..

BOILERPLATE_HEADER="$(realpath hack/boilerplate.go.txt)"

BASE=github.com/kcp-dev/kcp-operator
MODULE="$BASE/sdk"
SDK_DIR=sdk
SDK_PKG="$MODULE"
APIS_PKG="$MODULE/apis"

# install necessary tooling
APPLYCONFIGURATION_GEN="$(UGET_PRINT_PATH=relative make --no-print-directory install-applyconfiguration-gen)"
CLIENT_GEN="$(UGET_PRINT_PATH=relative make --no-print-directory install-client-gen)"
CONTROLLER_GEN="$(UGET_PRINT_PATH=relative make --no-print-directory install-controller-gen)"
CLUSTER_CLIENT_GEN="$(UGET_PRINT_PATH=relative make --no-print-directory install-cluster-client-gen)"
CLUSTER_INFORMER_GEN="$(UGET_PRINT_PATH=relative make --no-print-directory install-cluster-informer-gen)"
CLUSTER_LISTER_GEN="$(UGET_PRINT_PATH=relative make --no-print-directory install-cluster-lister-gen)"
RECONCILER_GEN="$(UGET_PRINT_PATH=relative make --no-print-directory install-reconciler-gen)"

set -x

# generate reconciling helpers
"$RECONCILER_GEN" --config hack/reconciling.yaml > pkg/reconciling/zz_generated_reconcile.go

# generate RBAC, webhooks and deepcopy funcs
"$CONTROLLER_GEN" \
  rbac:roleName=manager-role webhook object \
  paths="./..."

# generate CRDs
"$CONTROLLER_GEN" \
  crd \
  paths="./sdk/apis/operator/..." \
  output:crd:artifacts:config=config/crd/bases

"$CONTROLLER_GEN" \
  crd \
  paths="./sdk/apis/deploy/..." \
  output:crd:artifacts:config=config/crd/deploy/bases

# generate SDK
rm -rf -- $SDK_DIR/{applyconfiguration,clientset,informers,listers}

"$APPLYCONFIGURATION_GEN" \
  --go-header-file "$BOILERPLATE_HEADER" \
  --output-dir $SDK_DIR/applyconfiguration \
  --output-pkg $SDK_PKG/applyconfiguration \
  $APIS_PKG/operator/v1alpha1 \
  $APIS_PKG/deploy/v1alpha1

"$CLIENT_GEN" \
  --input-base "" \
  --input $APIS_PKG/operator/v1alpha1 \
  --input $APIS_PKG/deploy/v1alpha1 \
  --clientset-name versioned \
  --go-header-file "$BOILERPLATE_HEADER" \
  --output-dir $SDK_DIR/clientset \
  --output-pkg $SDK_PKG/clientset

# cluster-aware clientset, listers and informers (kcp code-generator v3);
# these must run from within the SDK module.
ROOT_DIR="$(pwd)"
(
  cd "$SDK_DIR"

  "$ROOT_DIR/$CLUSTER_CLIENT_GEN" \
    --go-header-file "$BOILERPLATE_HEADER" \
    --output-dir clientset/versioned/cluster \
    --output-pkg $SDK_PKG/clientset/versioned/cluster \
    --input-base "$(pwd)/apis" \
    --input operator/v1alpha1 \
    --input deploy/v1alpha1 \
    --single-cluster-versioned-clientset-pkg $SDK_PKG/clientset/versioned \
    --single-cluster-applyconfigurations-pkg $SDK_PKG/applyconfiguration

  "$ROOT_DIR/$CLUSTER_LISTER_GEN" \
    --go-header-file "$BOILERPLATE_HEADER" \
    --output-dir listers \
    --output-pkg $SDK_PKG/listers \
    $APIS_PKG/operator/v1alpha1 \
    $APIS_PKG/deploy/v1alpha1

  "$ROOT_DIR/$CLUSTER_INFORMER_GEN" \
    --go-header-file "$BOILERPLATE_HEADER" \
    --output-dir informers/externalversions \
    --output-pkg $SDK_PKG/informers/externalversions \
    --versioned-clientset-pkg $SDK_PKG/clientset/versioned/cluster \
    --listers-pkg $SDK_PKG/listers \
    --single-cluster-versioned-clientset-pkg $SDK_PKG/clientset/versioned \
    $APIS_PKG/operator/v1alpha1 \
    $APIS_PKG/deploy/v1alpha1
)

make --no-print-directory imports
