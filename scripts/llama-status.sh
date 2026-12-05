#!/bin/bash
# One-shot status for each llama-*@N systemd user service (no monitoring loop).
# Shows: enabled/disabled, active/inactive (+ running/since), and the HTTP port if known.

set -u

GREEN="\e[32m"
RESET="\e[0m"

printf "%-28s %-9s %-9s %s\n" "SERVICE" "ENABLED" "ACTIVE" "DETAILS"
printf "%s\n" "--------------------------------------------------------------------"

found=0
# all instantiated llama units, e.g. llama-qwen4-35b@0.service
while IFS= read -r unit; do
	found=1
	enabled="$(systemctl --user is-enabled "$unit" 2>&1)"
	active="$(systemctl --user is-active "$unit" 2>&1)"

	details=""
	if [ "$active" = "active" ]; then
		since="$(systemctl --user show "$unit" -p ActiveEnterTimestamp --value 2>/dev/null)"
		details="since ${since}"

		# check the 993N port scheme (only meaningful for active units;
		# instance numbers collide between different llama-XXX templates)
		inst="${unit##*@}"; inst="${inst%.service}"
		if [[ "$inst" =~ ^[0-9]+$ ]]; then
			port="993${inst}"
			if ss -tln 2>/dev/null | grep -q ":${port}\b"; then
				details="${details}, listening on :${port}"
			else
				details="${details}, port :${port} not listening"
			fi
		fi
	fi

	# colorize good states ('enabled', 'active') in green; pad to column
	# width first so escape bytes don't break printf alignment
	if [ "$enabled" = "enabled" ]; then
		enabled="${GREEN}$(printf '%-9s' enabled)${RESET}"
	else
		enabled="$(printf '%-9s' "$enabled")"
	fi
	if [ "$active" = "active" ]; then
		active="${GREEN}$(printf '%-9s' active)${RESET}"
	else
		active="$(printf '%-9s' "$active")"
	fi

	printf "%-28s %b %b %s\n" "$unit" "$enabled" "$active" "$details"
done < <(systemctl --user list-units --all --no-legend 'llama-*.service' 2>/dev/null | awk '{print $1}' | grep '@')

[ "$found" -eq 1 ] || echo "no llama-*@* user services found" >&2