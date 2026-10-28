<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreBudgetRequest extends FormRequest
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
            'amount' => [$creating ? 'required' : 'sometimes', 'numeric', 'min:0.01'],
            'category_id' => ['nullable', 'uuid', 'exists:categories,id'],
            'currency_id' => ['nullable', 'uuid', 'exists:currencies,id'],
            'period_type' => [$creating ? 'required' : 'sometimes', Rule::in(['monthly', 'yearly', 'custom'])],
            'start_date' => [$creating ? 'required' : 'sometimes', 'date'],
            'end_date' => [$creating ? 'required' : 'sometimes', 'date', 'after_or_equal:start_date'],
            'rollover_unused' => ['sometimes', 'boolean'],
            'notify_at_80' => ['sometimes', 'boolean'],
            'notify_at_100' => ['sometimes', 'boolean'],
        ];
    }
}
