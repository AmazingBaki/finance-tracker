<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Currency;
use App\Services\ExchangeRateService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CurrencyController extends Controller
{
    public function __construct(
        protected ExchangeRateService $rateService
    ) {}

    /**
     * GET /currencies
     */
    public function index(): JsonResponse
    {
        $currencies = Currency::where('is_active', true)
            ->orderBy('code')
            ->get();

        return response()->json(['data' => $currencies]);
    }

    /**
     * GET /exchange-rates
     */
    public function rates(Request $request): JsonResponse
    {
        $data = $this->rateService->getRatesForUser($request->user());

        return response()->json(['data' => $data]);
    }

    /**
     * POST /exchange-rates/manual
     */
    public function setManualRate(Request $request): JsonResponse
    {
        $request->validate([
            'from_currency_id' => 'required|uuid|exists:currencies,id',
            'to_currency_id' => 'required|uuid|exists:currencies,id|different:from_currency_id',
            'rate' => 'required|numeric|gt:0',
            'date' => 'nullable|date',
        ]);

        $record = $this->rateService->setManualRate(
            $request->user()->id,
            $request->input('from_currency_id'),
            $request->input('to_currency_id'),
            (float) $request->input('rate'),
            $request->input('date')
        );

        return response()->json([
            'message' => 'Курс успешно сохранён',
            'data' => $record,
        ]);
    }

    /**
     * POST /exchange-rates/sync
     */
    public function syncRates(): JsonResponse
    {
        $saved = $this->rateService->fetchAndStoreLatestRates();

        return response()->json([
            'message' => 'Курсы валют успешно обновлены',
            'count' => count($saved),
        ]);
    }

    /**
     * PATCH /user/base-currency
     */
    public function updateBaseCurrency(Request $request): JsonResponse
    {
        $request->validate([
            'currency_id' => 'required|uuid|exists:currencies,id',
            'recalculate_history' => 'nullable|boolean',
        ]);

        $user = $request->user();
        $user->base_currency_id = $request->input('currency_id');
        $user->save();
        $user->load('baseCurrency');

        $recalculated = 0;
        if ($request->boolean('recalculate_history', true)) {
            $recalculated = $this->rateService->recalculateUserBaseAmounts($user);
        }

        return response()->json([
            'message' => 'Базовая валюта успешно изменена',
            'data' => [
                'base_currency' => $user->baseCurrency,
                'recalculated_records' => $recalculated,
            ],
        ]);
    }

    /**
     * POST /user/recalculate-base-amounts
     */
    public function recalculate(Request $request): JsonResponse
    {
        $count = $this->rateService->recalculateUserBaseAmounts($request->user());

        return response()->json([
            'message' => 'Пересчёт в базовую валюту завершён',
            'recalculated' => $count,
        ]);
    }
}
