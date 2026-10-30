<?php

namespace Database\Seeders;

use App\Models\BankLogo;
use Illuminate\Database\Seeder;

class BankLogoSeeder extends Seeder
{
    public function run(): void
    {
        $banks = [
            [
                'name' => 'MBank',
                'code' => 'mbank',
                'color' => '#10B981',
                'logo_path' => 'https://raw.githubusercontent.com/arxdeus/assets/main/banks/mbank.svg',
            ],
            [
                'name' => 'Optima Bank',
                'code' => 'optima',
                'color' => '#EF4444',
                'logo_path' => 'https://raw.githubusercontent.com/arxdeus/assets/main/banks/optima.svg',
            ],
            [
                'name' => 'Demir Bank',
                'code' => 'demir',
                'color' => '#3B82F6',
                'logo_path' => 'https://raw.githubusercontent.com/arxdeus/assets/main/banks/demir.svg',
            ],
            [
                'name' => 'Bakai Bank',
                'code' => 'bakai',
                'color' => '#6366F1',
                'logo_path' => 'https://raw.githubusercontent.com/arxdeus/assets/main/banks/bakai.svg',
            ],
            [
                'name' => 'Kaspi Bank',
                'code' => 'kaspi',
                'color' => '#DC2626',
                'logo_path' => 'https://raw.githubusercontent.com/arxdeus/assets/main/banks/kaspi.svg',
            ],
            [
                'name' => 'Halyk Bank',
                'code' => 'halyk',
                'color' => '#059669',
                'logo_path' => 'https://raw.githubusercontent.com/arxdeus/assets/main/banks/halyk.svg',
            ],
            [
                'name' => 'Сбербанк',
                'code' => 'sber',
                'color' => '#16A34A',
                'logo_path' => 'https://raw.githubusercontent.com/arxdeus/assets/main/banks/sber.svg',
            ],
            [
                'name' => 'Т-Банк (Тинькофф)',
                'code' => 'tbank',
                'color' => '#EAB308',
                'logo_path' => 'https://raw.githubusercontent.com/arxdeus/assets/main/banks/tbank.svg',
            ],
        ];

        foreach ($banks as $bank) {
            BankLogo::updateOrCreate(
                ['code' => $bank['code']],
                $bank
            );
        }
    }
}

