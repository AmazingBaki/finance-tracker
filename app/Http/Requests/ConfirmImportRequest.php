<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class ConfirmImportRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'account_id' => ['required', 'uuid', 'exists:accounts,id'],
            'bank' => ['required', 'string'],
            'file_name' => ['required', 'string', 'max:255'],
            'rows' => ['required', 'array', 'min:1'],
            'rows.*.date' => ['required', 'date'],
            'rows.*.amount' => ['required', 'numeric', 'gt:0'],
            'rows.*.type' => ['required', 'string', 'in:income,expense'],
            'rows.*.description' => ['nullable', 'string', 'max:255'],
            'rows.*.category_id' => ['nullable', 'uuid', 'exists:categories,id'],
            'rows.*.selected' => ['required', 'boolean'],
        ];
    }
}
