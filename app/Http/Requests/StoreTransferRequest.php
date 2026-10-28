<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreTransferRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $creating = $this->isMethod('post');

        return [
            'from_account_id' => [$creating ? 'required' : 'sometimes', 'uuid', 'different:to_account_id'],
            'to_account_id' => [$creating ? 'required' : 'sometimes', 'uuid'],
            'source_amount' => [$creating ? 'required' : 'sometimes', 'numeric', 'gt:0'],
            'destination_amount' => ['nullable', 'numeric', 'gt:0'],
            'exchange_rate' => ['nullable', 'numeric', 'gt:0'],
            'transaction_date' => [$creating ? 'required' : 'sometimes', 'date'],
            'description' => ['nullable', 'string', 'max:2000'],
        ];
    }
}
