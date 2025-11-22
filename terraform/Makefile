ifneq (,$(wildcard ./.env))
    include .env
    export
endif

init:
	tofu init -upgrade

build-worker:
	cd ../worker && bun install && bun build ./src/index.ts --outfile=./dist/worker.js --target=browser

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