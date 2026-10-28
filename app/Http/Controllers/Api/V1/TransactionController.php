<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreTransactionRequest;
use App\Http\Resources\TransactionResource;
use App\Models\Transaction;
use App\Services\TransactionService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

class TransactionController extends Controller
{
    public function __construct(private readonly TransactionService $service) {}

    public function index(Request $request): AnonymousResourceCollection
    {
        $transactions = Transaction::query()
            ->where('user_id', $request->user()->id)
            ->with(['account.currency', 'category', 'attachments', 'transfer.fromAccount.currency', 'transfer.toAccount.currency'])
            ->when($request->filled('account_id'), fn ($query) => $query->where('account_id', $request->input('account_id')))
            ->when($request->boolean('uncategorized'), fn ($query) => $query->whereNull('category_id'))
            ->when(! $request->boolean('uncategorized') && $request->filled('category_id'), fn ($query) => $query->where('category_id', $request->input('category_id')))
            ->when($request->filled('type'), fn ($query) => $query->where('type', $request->input('type')))
            ->when($request->filled('from'), fn ($query) => $query->where('transaction_date', '>=', $request->date('from')))
            ->when($request->filled('to'), fn ($query) => $query->where('transaction_date', '<=', $request->date('to')->endOfDay()))
            ->latest('transaction_date')
            ->paginate(min($request->integer('per_page', 30), 100));

        return TransactionResource::collection($transactions);
    }

    public function store(StoreTransactionRequest $request): TransactionResource
    {
        return new TransactionResource($this->service->create($request->user(), $request->validated()));
    }

    public function show(Request $request, string $transaction): TransactionResource
    {
        return new TransactionResource($this->findOwned($request, $transaction)->load(['account.currency', 'category', 'attachments']));
    }

    public function update(StoreTransactionRequest $request, string $transaction): TransactionResource
    {
        return new TransactionResource($this->service->update(
            $request->user(),
            $this->findOwned($request, $transaction),
            $request->validated(),
        ));
    }

    public function destroy(Request $request, string $transaction): Response
    {
        $this->service->delete($request->user(), $this->findOwned($request, $transaction));

        return response()->noContent();
    }

    private function findOwned(Request $request, string $id): Transaction
    {
        return Transaction::query()->where('user_id', $request->user()->id)->findOrFail($id);
    }
}
