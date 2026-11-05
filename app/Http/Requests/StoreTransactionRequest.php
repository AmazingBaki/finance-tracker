<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreTransactionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $creating = $this->isMethod('post');

        return [
            // The mobile client supplies a UUID so an online create and an
            // offline queued create refer to the same transaction.
            'id' => ['sometimes', 'nullable', 'uuid'],
            'account_id' => [$creating ? 'required' : 'sometimes', 'uuid'],
            'category_id' => ['nullable', 'uuid'],
            'type' => [$creating ? 'required' : 'sometimes', Rule::in(['income', 'expense'])],
            'amount' => [$creating ? 'required' : 'sometimes', 'numeric', 'gt:0'],
            'exchange_rate' => ['nullable', 'numeric', 'gt:0'],
            'transaction_date' => [$creating ? 'required' : 'sometimes', 'date'],
            'merchant' => ['nullable', 'string', 'max:255'],
            'description' => ['nullable', 'string', 'max:2000'],
        ];
    }
}
