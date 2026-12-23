
validate_username() {
	local u="$1"
	[ -z "$u" ] && { echo "Username cannot be empty" >&2; return 1; }
	[ ${#u} -gt 31 ] && { echo "Username too long (max 31 chars)" >&2; return 1; }
	[[ "$u" =~ ^[a-zA-Z0-9_-]+$ ]] \
		|| { echo "Use only letters, numbers, underscore, hyphen" >&2; return 1; }
	[[ "$u" =~ ^[a-zA-Z_] ]] \
		|| { echo "Must start with a letter or underscore" >&2; return 1; }
	return 0
}

validate_password() {
	[ -z "$1" ] && { echo "Password cannot be empty" >&2; return 1; }
	[ ${#1} -lt 4 ] && { echo "Minimum 4 characters" >&2; return 1; }
	return 0
}

prompt_username() {
	local var_name="$1"
	local value
	while true; do
		read -r -p "Username (default 'Apple'): " value
		value="${value:=Apple}"
		if msg=$(validate_username "$value"); then
			printf -v "$var_name" '%s' "$value"
			return 0
		else
			warn "$msg"
		fi
	done
}

prompt_password() {
	local var_name="$1"
	local value
	while true; do
		if [ -t 0 ]; then
			read -r -s -p "Password (default '1234'): " value
			printf '\n' >&2
		else
			read -r value
		fi
		value="${value:=1234}"
		if msg=$(validate_password "$value"); then
			printf -v "$var_name" '%s' "$value"
			return 0
		else
			warn "$msg"
		fi
	done
}
