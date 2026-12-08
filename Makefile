.PHONY: up down sh test fresh

up:
	docker compose up -d --build --wait

down:
	docker compose down

sh:
	docker compose exec app sh

test:
	docker compose exec app php artisan test

fresh:
	docker compose exec app php artisan migrate:fresh --seed
