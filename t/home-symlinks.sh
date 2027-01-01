# shellcheck shell=bash

# resolved at top level: inside a zsh function $0 is the function name
P6_JS_T_MODULE_DIR=$(cd "$(dirname "$0")/.." && pwd)

main() {

	# Support CI (P6_DFZ_SRC_P6M7G8_DOTFILES_DIR=.) and local dev environments
	local p6df_root
	p6df_root="$(cd "${P6_DFZ_SRC_P6M7G8_DOTFILES_DIR:-.}" && pwd)"

	local p6common_dir="$p6df_root/p6common"
	. "$p6common_dir/lib/_bootstrap.sh"
	p6_bootstrap "$p6common_dir"

	# HOME is a throwaway directory; the real HOME is never touched
	local tmp
	tmp=$(mktemp -d)
	mkdir -p "$tmp/home"

	(
		HOME="$tmp/home"
		P6_DFZ_SRC_DIR="$tmp/src"
		P6_DFZ_SRC_P6M7G8_DOTFILES_DIR="$p6df_root"
		. "$P6_JS_T_MODULE_DIR/init.zsh"
		p6df::modules::js::home::symlinks
	) >/dev/null 2>&1

	local home="$tmp/home"

	p6_test_setup "5"

	p6_test_start "HOME .npm is a real folder, not a link"
	(
		local kind=real
		[ -L "$home/.npm" ] && kind="link"
		p6_test_assert_eq "$kind" "real" "HOME .npm is real"
		p6_test_assert_dir_exists "$home/.npm" "HOME .npm exists"
	)
	p6_test_finish

	p6_test_start "anonymous-cli-metrics.json is a link into the module"
	(
		p6_test_assert_eq "$(readlink "$home/.npm/anonymous-cli-metrics.json")" "$p6df_root/p6df-js/share/.npm/anonymous-cli-metrics.json" "metrics link target"
	)
	p6_test_finish

	p6_test_start "only anonymous-cli-metrics.json is linked under HOME .npm"
	(
		local links
		# find lists dotfiles too and avoids unmatched globs (zsh errors on them)
		links=$(find "$home/.npm" -mindepth 1 -maxdepth 1 -type l | while read -r f; do
			printf ' %s' "${f##*/}"
		done)
		p6_test_assert_eq "$links" " anonymous-cli-metrics.json" "one link"
	)
	p6_test_finish

	p6_test_start "no cache or log path is linked"
	(
		local n=0
		[ -L "$home/.npm/_cacache" ] && n=1
		[ -L "$home/.npm/_logs" ] && n=1
		p6_test_assert_eq "$n" "0" "no cache or log links"
	)
	p6_test_finish

	rm -rf "$tmp"

	p6_test_teardown
}

main "$@"
