<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\Transaction;
use App\Services\TransactionService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class TransactionController extends Controller
{
    public function __construct(
        protected TransactionService $service
    ) {}

    public function store(Request $request): RedirectResponse
    {
        $user = $request->user();

        $data = $request->validate([
            'account_id' => [
                'required',
                'uuid',
                Rule::exists('accounts', 'id')->where('user_id', $user->id),
            ],
            'category_id' => ['required', 'uuid', 'exists:categories,id'],
            'type' => ['required', Rule::in(['expense', 'income'])],
            'amount' => ['required', 'numeric', 'min:0.01'],
            'transacted_at' => ['nullable', 'date'],
            'transaction_date' => ['nullable', 'date'],
            'note' => ['nullable', 'string', 'max:500'],
            'description' => ['nullable', 'string', 'max:500'],
        ]);

        $transactionDate = $data['transaction_date'] ?? $data['transacted_at'] ?? now()->toDateTimeString();
        $description = $data['description'] ?? $data['note'] ?? null;

        $payload = [
            'account_id' => $data['account_id'],
            'category_id' => $data['category_id'],
            'type' => $data['type'],
            'amount' => $data['amount'],
            'transaction_date' => $transactionDate,
            'description' => $description,
        ];

        $this->service->create($user, $payload);

        $typeName = $data['type'] === 'expense' ? 'Расход' : 'Доход';

        return redirect()->route('dashboard')->with('success', "{$typeName} на сумму {$data['amount']} успешно записан!");
    }

    public function destroy(Request $request, string $id): RedirectResponse
    {
        $user = $request->user();
        $transaction = Transaction::query()->where('user_id', $user->id)->findOrFail($id);

        $this->service->delete($user, $transaction);

        return redirect()->back()->with('success', 'Операция успешно удалена!');
    }
}
