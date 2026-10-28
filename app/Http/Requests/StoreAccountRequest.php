<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreAccountRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $creating = $this->isMethod('post');

        return [
            'name' => [$creating ? 'required' : 'sometimes', 'string', 'max:100'],
            'type' => [$creating ? 'required' : 'sometimes', Rule::in(['cash', 'bank_card', 'bank_account', 'deposit', 'credit_card', 'electronic_wallet', 'investment'])],
            'currency_id' => $creating ? ['required', 'uuid', 'exists:currencies,id'] : ['prohibited'],
            'initial_balance' => [$creating ? 'required' : 'sometimes', 'numeric'],
            'color' => ['nullable', 'string', 'max:16'],
            'icon' => ['nullable', 'string', 'max:64'],
            'include_in_total' => ['sometimes', 'boolean'],
            'is_archived' => ['sometimes', 'boolean'],
        ];
    }
}
