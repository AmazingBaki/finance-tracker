<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreLoanPaymentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'amount' => 'required|numeric|gt:0',
            'principal_part' => 'nullable|numeric|min:0',
            'interest_part' => 'nullable|numeric|min:0',
            'account_id' => 'nullable|uuid|exists:accounts,id',
            'payment_date' => 'nullable|date',
            'is_early' => 'nullable|boolean',
            'early_type' => 'nullable|in:reduce_term,reduce_payment',
            'notes' => 'nullable|string|max:255',
        ];
    }
}
