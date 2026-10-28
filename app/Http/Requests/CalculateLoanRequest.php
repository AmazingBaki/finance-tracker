<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class CalculateLoanRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'total_amount' => 'required|numeric|gt:0',
            'down_payment' => 'nullable|numeric|min:0',
            'interest_rate' => 'required|numeric|min:0|max:100',
            'term_months' => 'required|integer|min:1|max:600',
            'payment_type' => 'nullable|in:annuity,differentiated',
            'start_date' => 'nullable|date',
            'payment_day' => 'nullable|integer|min:1|max:31',
        ];
    }
}
