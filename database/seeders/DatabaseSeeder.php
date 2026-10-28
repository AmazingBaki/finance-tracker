<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Currency;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        foreach ([
            ['code' => 'KGS', 'name' => 'Kyrgyzstani som', 'symbol' => 'сом'],
            ['code' => 'USD', 'name' => 'US dollar', 'symbol' => '$'],
            ['code' => 'EUR', 'name' => 'Euro', 'symbol' => '€'],
            ['code' => 'KZT', 'name' => 'Kazakhstani tenge', 'symbol' => '₸'],
            ['code' => 'RUB', 'name' => 'Russian ruble', 'symbol' => '₽'],
        ] as $currency) {
            Currency::query()->firstOrCreate(['code' => $currency['code']], $currency);
        }

        foreach ([
            ['type' => 'expense', 'name' => 'Продукты', 'icon' => 'shopping_cart', 'color' => '#4CAF50'],
            ['type' => 'expense', 'name' => 'Транспорт', 'icon' => 'directions_car', 'color' => '#2196F3'],
            ['type' => 'expense', 'name' => 'Жильё', 'icon' => 'home', 'color' => '#795548'],
            ['type' => 'expense', 'name' => 'Здоровье', 'icon' => 'health_and_safety', 'color' => '#F44336'],
            ['type' => 'expense', 'name' => 'Образование', 'icon' => 'school', 'color' => '#673AB7'],
            ['type' => 'expense', 'name' => 'Развлечения', 'icon' => 'movie', 'color' => '#E91E63'],
            ['type' => 'income', 'name' => 'Зарплата', 'icon' => 'payments', 'color' => '#009688'],
            ['type' => 'income', 'name' => 'Подарок', 'icon' => 'redeem', 'color' => '#FF9800'],
            ['type' => 'income', 'name' => 'Прочий доход', 'icon' => 'add_circle', 'color' => '#607D8B'],
        ] as $category) {
            Category::query()->firstOrCreate(
                ['user_id' => null, 'type' => $category['type'], 'name' => $category['name']],
                [...$category, 'is_system' => true],
            );
        }
    }
}
