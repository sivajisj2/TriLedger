.PHONY: doctor up down status logs test
doctor:
	@powershell -NoProfile -ExecutionPolicy Bypass -File scripts/doctor.ps1
up:
	docker compose up --build -d
down:
	docker compose down
status:
	docker compose ps
logs:
	docker compose logs -f --tail=100
test:
	cargo test --manifest-path backend/Cargo.toml
