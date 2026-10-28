<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreDebtRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $creating = $this->isMethod('post');

        return [
            'type' => [$creating ? 'required' : 'sometimes', Rule::in(['i_owe', 'they_owe'])],
            'person_name' => [$creating ? 'required' : 'sometimes', 'string', 'max:100'],
            'person_phone' => ['nullable', 'string', 'max:50'],
            'amount' => [$creating ? 'required' : 'sometimes', 'numeric', 'min:0.01'],
            'paid_amount' => ['sometimes', 'numeric', 'min:0'],
            'issue_date' => [$creating ? 'required' : 'sometimes', 'date'],
            'due_date' => ['nullable', 'date'],
            'currency_id' => ['nullable', 'uuid', 'exists:currencies,id'],
            'description' => ['nullable', 'string'],
            'account_id' => ['nullable', 'uuid', 'exists:accounts,id'],
            'status' => ['sometimes', Rule::in(['active', 'settled', 'cancelled'])],
        ];
    }
}
