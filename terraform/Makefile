ifneq (,$(wildcard ./.env))
    include .env
    export
endif

init:
	tofu init -upgrade
plan:
	tofu plan
apply:
	tofu apply
validate:
	tofu validate
fmt:
	tofu fmt
destroy:
	tofu destroy -auto-approve
output:
	tofu output
show_admin_password:
	@echo "Admin Password:"
	@tofu output -raw admin_password