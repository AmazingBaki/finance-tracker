<?php

namespace App\Services;

use App\Models\Currency;
use App\Models\ExchangeRate;
use App\Models\Transaction;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class ExchangeRateService
{
    /**
     * Default baseline rates against KGS (1 unit of currency = X KGS).
     */
    protected array $fallbackKgsRates = [
        'KGS' => 1.0,
        'USD' => 87.50,
        'EUR' => 94.80,
        'RUB' => 0.92,
        'KZT' => 0.18,
    ];

    /**
     * Get exchange rate from one currency to another (multiplier: amount_in_to = amount_in_from * rate).
     */
    public function getRate(
        string $fromCurrencyId,
        string $toCurrencyId,
        ?string $date = null,
        ?string $userId = null
    ): float {
        if ($fromCurrencyId === $toCurrencyId) {
            return 1.0;
        }

        $dateObj = $date ? Carbon::parse($date)->toDateString() : Carbon::today()->toDateString();

        // 1. Check user custom manual rate
        if ($userId) {
            $userRate = ExchangeRate::query()
                ->where('user_id', $userId)
                ->where('from_currency_id', $fromCurrencyId)
                ->where('to_currency_id', $toCurrencyId)
                ->whereDate('rate_date', '<=', $dateObj)
                ->orderByDesc('rate_date')
                ->value('rate');

            if ($userRate !== null && $userRate > 0) {
                return (float) $userRate;
            }

            // User inverse rate
            $userInverse = ExchangeRate::query()
                ->where('user_id', $userId)
                ->where('from_currency_id', $toCurrencyId)
                ->where('to_currency_id', $fromCurrencyId)
                ->whereDate('rate_date', '<=', $dateObj)
                ->orderByDesc('rate_date')
                ->value('rate');

            if ($userInverse !== null && $userInverse > 0) {
                return round(1.0 / (float) $userInverse, 8);
            }
        }

        // 2. Check system recorded rate
        $systemRate = ExchangeRate::query()
            ->whereNull('user_id')
            ->where('from_currency_id', $fromCurrencyId)
            ->where('to_currency_id', $toCurrencyId)
            ->whereDate('rate_date', '<=', $dateObj)
            ->orderByDesc('rate_date')
            ->value('rate');

        if ($systemRate !== null && $systemRate > 0) {
            return (float) $systemRate;
        }

        // System inverse rate
        $systemInverse = ExchangeRate::query()
            ->whereNull('user_id')
            ->where('from_currency_id', $toCurrencyId)
            ->where('to_currency_id', $fromCurrencyId)
            ->whereDate('rate_date', '<=', $dateObj)
            ->orderByDesc('rate_date')
            ->value('rate');

        if ($systemInverse !== null && $systemInverse > 0) {
            return round(1.0 / (float) $systemInverse, 8);
        }

        // 3. Fallback calculation via baseline rates
        $fromCurrency = Currency::find($fromCurrencyId);
        $toCurrency = Currency::find($toCurrencyId);

        if ($fromCurrency && $toCurrency) {
            $fromCode = $fromCurrency->code;
            $toCode = $toCurrency->code;

            $fromToKgs = $this->fallbackKgsRates[$fromCode] ?? 1.0;
            $toToKgs = $this->fallbackKgsRates[$toCode] ?? 1.0;

            if ($toToKgs > 0) {
                return round($fromToKgs / $toToKgs, 8);
            }
        }

        return 1.0;
    }

    /**
     * Convert an amount between currencies.
     */
    public function convert(
        float $amount,
        string $fromCurrencyId,
        string $toCurrencyId,
        ?string $date = null,
        ?string $userId = null
    ): float {
        $rate = $this->getRate($fromCurrencyId, $toCurrencyId, $date, $userId);

        return round($amount * $rate, 4);
    }

    /**
     * Set a custom manual exchange rate for a user.
     */
    public function setManualRate(
        string $userId,
        string $fromCurrencyId,
        string $toCurrencyId,
        float $rate,
        ?string $date = null
    ): ExchangeRate {
        $dateStr = $date ? Carbon::parse($date)->toDateString() : Carbon::today()->toDateString();

        // Save direct rate
        $record = ExchangeRate::updateOrCreate(
            [
                'user_id' => $userId,
                'from_currency_id' => $fromCurrencyId,
                'to_currency_id' => $toCurrencyId,
                'rate_date' => $dateStr,
            ],
            [
                'rate' => $rate,
                'source' => 'manual',
                'is_custom' => true,
            ]
        );

        // Save inverse rate
        if ($rate > 0) {
            ExchangeRate::updateOrCreate(
                [
                    'user_id' => $userId,
                    'from_currency_id' => $toCurrencyId,
                    'to_currency_id' => $fromCurrencyId,
                    'rate_date' => $dateStr,
                ],
                [
                    'rate' => round(1.0 / $rate, 8),
                    'source' => 'manual',
                    'is_custom' => true,
                ]
            );
        }

        return $record->load(['fromCurrency', 'toCurrency']);
    }

    /**
     * Fetch automatic exchange rates from online API or fallback and store for today.
     */
    public function fetchAndStoreLatestRates(): array
    {
        $today = Carbon::today()->toDateString();
        $currencies = Currency::where('is_active', true)->get()->keyBy('code');

        $ratesAgainstUsd = [];

        try {
            $response = Http::timeout(4)->get('https://open.er-api.com/v6/latest/USD');
            if ($response->successful() && isset($response->json()['rates'])) {
                $ratesAgainstUsd = $response->json()['rates'];
            }
        } catch (\Throwable $e) {
            Log::info('ExchangeRateService: External API unreachable, using baseline rates: '.$e->getMessage());
        }

        // Default / fallback rates if API fails or specific currency missing
        $usdToKgs = $ratesAgainstUsd['KGS'] ?? $this->fallbackKgsRates['USD'];
        $usdToEur = $ratesAgainstUsd['EUR'] ?? (1.0 / ($this->fallbackKgsRates['EUR'] / $this->fallbackKgsRates['USD']));
        $usdToRub = $ratesAgainstUsd['RUB'] ?? (1.0 / ($this->fallbackKgsRates['RUB'] / $this->fallbackKgsRates['USD']));
        $usdToKzt = $ratesAgainstUsd['KZT'] ?? (1.0 / ($this->fallbackKgsRates['KZT'] / $this->fallbackKgsRates['USD']));

        $ratesMap = [
            'USD' => 1.0,
            'KGS' => (float) $usdToKgs,
            'EUR' => (float) $usdToEur,
            'RUB' => (float) $usdToRub,
            'KZT' => (float) $usdToKzt,
        ];

        $saved = [];

        foreach ($currencies as $fromCode => $fromModel) {
            foreach ($currencies as $toCode => $toModel) {
                if ($fromCode === $toCode) {
                    continue;
                }

                $fromRateToUsd = $ratesMap[$fromCode] ?? 1.0;
                $toRateToUsd = $ratesMap[$toCode] ?? 1.0;

                // 1 unit of fromCode = (toRateToUsd / fromRateToUsd) units of toCode
                $rate = $fromRateToUsd > 0 ? round($toRateToUsd / $fromRateToUsd, 8) : 1.0;

                $record = ExchangeRate::updateOrCreate(
                    [
                        'user_id' => null,
                        'from_currency_id' => $fromModel->id,
                        'to_currency_id' => $toModel->id,
                        'rate_date' => $today,
                    ],
                    [
                        'rate' => $rate,
                        'source' => 'auto',
                        'is_custom' => false,
                    ]
                );

                $saved[] = [
                    'from' => $fromCode,
                    'to' => $toCode,
                    'rate' => $rate,
                ];
            }
        }

        return $saved;
    }

    /**
     * Get rates for all active currencies relative to user's base currency.
     */
    public function getRatesForUser(User $user): array
    {
        $baseCurrency = $user->baseCurrency ?? Currency::where('code', 'KGS')->first();
        if (! $baseCurrency) {
            return [];
        }

        $currencies = Currency::where('is_active', true)->orderBy('code')->get();
        $today = Carbon::today()->toDateString();
        $result = [];

        foreach ($currencies as $c) {
            if ($c->id === $baseCurrency->id) {
                $result[] = [
                    'currency_id' => $c->id,
                    'code' => $c->code,
                    'name' => $c->name,
                    'symbol' => $c->symbol,
                    'is_base' => true,
                    'rate_to_base' => 1.0,
                    'rate_from_base' => 1.0,
                    'is_custom' => false,
                    'source' => 'system',
                ];

                continue;
            }

            // 1 unit of foreign currency = X units of base currency
            $rateToBase = $this->getRate($c->id, $baseCurrency->id, $today, $user->id);
            // 1 unit of base currency = X units of foreign currency
            $rateFromBase = $this->getRate($baseCurrency->id, $c->id, $today, $user->id);

            // Check if user set a custom manual rate
            $hasCustom = ExchangeRate::query()
                ->where('user_id', $user->id)
                ->where('from_currency_id', $c->id)
                ->where('to_currency_id', $baseCurrency->id)
                ->exists();

            $result[] = [
                'currency_id' => $c->id,
                'code' => $c->code,
                'name' => $c->name,
                'symbol' => $c->symbol,
                'is_base' => false,
                'rate_to_base' => $rateToBase,
                'rate_from_base' => $rateFromBase,
                'is_custom' => $hasCustom,
                'source' => $hasCustom ? 'manual' : 'auto',
            ];
        }

        return [
            'base_currency' => [
                'id' => $baseCurrency->id,
                'code' => $baseCurrency->code,
                'name' => $baseCurrency->name,
                'symbol' => $baseCurrency->symbol,
            ],
            'rates' => $result,
        ];
    }

    /**
     * Recalculate historical transactions amount_in_base_currency for user.
     */
    public function recalculateUserBaseAmounts(User $user): int
    {
        $baseCurrencyId = $user->base_currency_id;
        if (! $baseCurrencyId) {
            return 0;
        }

        $transactions = Transaction::where('user_id', $user->id)->with('account')->get();
        $updatedCount = 0;

        foreach ($transactions as $tx) {
            $accCurrencyId = $tx->currency_id ?? $tx->account?->currency_id;
            if (! $accCurrencyId) {
                continue;
            }

            if ($accCurrencyId === $baseCurrencyId) {
                $tx->exchange_rate = 1.0;
                $tx->amount_in_base_currency = $tx->amount;
            } else {
                $txDate = $tx->transaction_date ? Carbon::parse($tx->transaction_date)->toDateString() : null;
                $rate = $this->getRate($accCurrencyId, $baseCurrencyId, $txDate, $user->id);
                $tx->exchange_rate = $rate;
                $tx->amount_in_base_currency = round((float) $tx->amount * $rate, 4);
            }

            $tx->save();
            $updatedCount++;
        }

        return $updatedCount;
    }
}
