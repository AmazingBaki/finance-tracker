<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreLoanRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'name' => 'required|string|max:150',
            'bank_name' => 'nullable|string|max:100',
            'currency_id' => 'nullable|uuid|exists:currencies,id',
            'account_id' => 'nullable|uuid|exists:accounts,id',
            'total_amount' => 'required|numeric|gt:0',
            'down_payment' => 'nullable|numeric|min:0',
            'interest_rate' => 'required|numeric|min:0|max:100',
            'term_months' => 'required|integer|min:1|max:600',
            'payment_type' => 'nullable|in:annuity,differentiated',
            'start_date' => 'required|date',
            'payment_day' => 'nullable|integer|min:1|max:31',
            'notes' => 'nullable|string|max:1000',
        ];
    }
}
