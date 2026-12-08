#!/bin/bash

my_name=$(basename $0)
exec 1>> /var/log/${my_name}.log
exec 2>&1

. /usr/local/bin/set_env.sh
export  KUBECONFIG=/etc/kubernetes/limited.conf  

echo "startup ($(date +'%Y-%m-%d %H:%M:%S'))"

# cleanup build directories
if [ ! -z "${build_dir}" -a "${build_dir}" != "/" ]; then
  find "${build_dir}"/ -type f -mtime +${age_before_purge} -print # -delete if ok
  find "${build_dir}"/ -type d -empty -print -delete 
fi

# gentoo files for image building
for file_type in packages distfiles; do
  podman run --rm --volume "${foundation_dir}"/portage-${portage_release}:/var/db/repos/gentoo  --volume "${foundation_dir}"/packages:/packages --volume "${foundation_dir}"/distfiles/:/distfiles $(podman image ls | grep my_builder | head -n 1 | awk '{print $3}') eclean ${file_type}
done

# defrag k8s etcd
etcdctl defrag

build_pattern='(^|/| )(podman(-remote)?( .*)? (build|bud)|buildah( .*)? (build|bud|from|run|commit|copy|add))( |$)'

if builds=$(pgrep -af "$build_pattern"); then
  echo "build running, skipping container and image cleanup:"
  echo "$builds"
else
  # your buildah rm loop and podman image prune here
  echo "no build running, cleaning up"
  # remove build containers which are not in use
  buildah containers --json \
    | jq -r '.[] | select(.builder == true) | .id' \
    | while read -r id; do
        mount=$(buildah inspect --format '{{.MountPoint}}' "$id")
        if [ -z "$mount" ]; then
          echo "Removing unmounted builder container: $id"
          buildah rm "$id"
        fi
      done
  
  # prune
  podman image prune --force
fi

# keep the two most recent versions
podman image ls --format json \
  | jq -r '
      map(select(
        (.Repository // "") != "" and (.Repository // "") != "<none>" and
        (.Tag // "") != "" and (.Tag // "") != "<none>"
      ))
      | group_by(.Repository)[]
      | sort_by(.Created)
      | reverse
      | .[2:][]
      | "\(.Repository):\(.Tag)"
    ' \
  | xargs -r podman image rm


# registry garbage collect
rc-service registry status && podman exec registry bin/registry garbage-collect --delete-untagged /var/lib/registry/config.yml
