<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreFinancialGoalRequest extends FormRequest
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
            'target_amount' => [$creating ? 'required' : 'sometimes', 'numeric', 'min:1'],
            'current_amount' => ['sometimes', 'numeric', 'min:0'],
            'target_date' => [$creating ? 'required' : 'sometimes', 'date'],
            'currency_id' => ['nullable', 'uuid', 'exists:currencies,id'],
            'color' => ['nullable', 'string', 'max:16'],
            'icon' => ['nullable', 'string', 'max:64'],
            'status' => ['sometimes', Rule::in(['active', 'completed', 'archived'])],
        ];
    }
}
