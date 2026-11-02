<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreAccountRequest;
use App\Http\Resources\AccountResource;
use App\Models\Account;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Validation\ValidationException;

class AccountController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $query = Account::query()
            ->where('user_id', $request->user()->id)
            ->with('currency')
            ->withCount('transactions');

        if ($request->boolean('archived_only')) {
            $query->where('is_archived', true);
        } elseif (! $request->boolean('include_archived', true)) {
            $query->where('is_archived', false);
        }

        $accounts = $query->orderBy('is_archived')
            ->orderBy('name')
            ->get();

        return AccountResource::collection($accounts);
    }

    public function store(StoreAccountRequest $request): AccountResource
    {
        $data = $request->validated();
        $account = Account::create([
            ...$data,
            'user_id' => $request->user()->id,
            'current_balance' => $data['initial_balance'],
        ]);

        return new AccountResource($account->load('currency')->loadCount('transactions'));
    }

    public function show(Request $request, string $account): AccountResource
    {
        return new AccountResource(
            $this->findOwned($request, $account)->load('currency')->loadCount('transactions')
        );
    }

    public function update(StoreAccountRequest $request, string $account): AccountResource
    {
        $model = $this->findOwned($request, $account);
        $data = $request->validated();

        $initialBalanceChanged = array_key_exists('initial_balance', $data) &&
            (float) $data['initial_balance'] !== (float) $model->initial_balance;

        $model->update($data);

        if ($initialBalanceChanged) {
            $model->recalculateBalance();
        }

        return new AccountResource($model->fresh('currency')->loadCount('transactions'));
    }

    public function destroy(Request $request, string $account): Response
    {
        $model = $this->findOwned($request, $account);

        \Illuminate\Support\Facades\DB::transaction(function () use ($model) {
            \App\Models\Transfer::where('from_account_id', $model->id)
                ->orWhere('to_account_id', $model->id)
                ->delete();
            $model->transactions()->delete();
            $model->forceDelete();
        });

        return response()->noContent();
    }

    public function archive(Request $request, string $account): AccountResource
    {
        $model = $this->findOwned($request, $account);
        $model->update(['is_archived' => true]);

        return new AccountResource($model->fresh('currency')->loadCount('transactions'));
    }

    public function unarchive(Request $request, string $account): AccountResource
    {
        $model = $this->findOwned($request, $account);
        $model->update(['is_archived' => false]);

        return new AccountResource($model->fresh('currency')->loadCount('transactions'));
    }

    private function findOwned(Request $request, string $id): Account
    {
        return Account::query()->where('user_id', $request->user()->id)->findOrFail($id);
    }
}
