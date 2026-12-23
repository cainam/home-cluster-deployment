- setup: https://wiki.gentoo.org/wiki/Creating_GitHub_Pull_Requests

- how do I test it? 
molecule builder with portage-local
pkgdev manifest to populate DISTDIR and create manifest


update molecule 26.12.0


opencode:
 I like to create a new ebuild and copy 26.03 ebuild file to 26.12. There are several dependencies in the ebuild, how do I check which ones are required or can be removed and
  which ones to change the version ?
 The analysis method to repeat for any future version: fetch the target version's sdist/wheel from PyPI, read project.dependencies (runtime) + the uv/tox dev dependency group (
  test), compare with the ebuild's RDEPEND/BDEPEND, drop entries that disappeared, add missing lower bounds, and refresh version-pinned test deps.


git clone --depth 1 https://codeberg.org/gentoo/gentoo.git
cd gentoo/
git checkout -b molecule-26.12.0
cd app-admin/ansible-molecule/
pkgdev manifest
emerge  dev-util/pkgdev dev-util/pkgcheck app-portage/gentoolkit
ACCEPT_KEYWORDS="~arm64" emerge dev-python/ansible-compat dev-python/pytest dev-python/ansible-compat dev-python/click dev-python/enrich dev-python/wcmatch dev-python/pytest-mock
USE="test" FEATURES="${FEATURES} test" ebuild ansible-molecule-26.12.0.ebuild clean fetch test install
git add .
git config user.name "Andi Wanske"
git config user.email "happy_cainam@pragmata.org"
git config --global user.signingkey 6E8...DB5
git config --global commit.gpgsign true
export GPG_TTY=$(tty)
pkgdev commit --signoff
pkgcheck scan --commits --net
git remote add codeberg ssh://git@codeberg.org/gentoo/gentoo
git log -1 --stat
git push codeberg HEAD:refs/for/master -o topic="molecule-26.12.0"


