<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class UpdateLoanRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'name' => 'sometimes|required|string|max:150',
            'bank_name' => 'nullable|string|max:100',
            'account_id' => 'nullable|uuid|exists:accounts,id',
            'payment_day' => 'nullable|integer|min:1|max:31',
            'status' => 'sometimes|required|in:active,paid_off,archived',
            'notes' => 'nullable|string|max:1000',
        ];
    }
}
