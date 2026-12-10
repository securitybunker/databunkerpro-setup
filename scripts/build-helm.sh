#!/bin/bash

cd "$(dirname "$0")/.." || exit 1

helm lint helm/databunkerpro
helm template test-release helm/databunkerpro
helm package helm/databunkerpro

