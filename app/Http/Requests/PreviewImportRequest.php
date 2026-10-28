<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class PreviewImportRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'file' => ['required', 'file', 'mimes:csv,txt,xlsx,xls', 'max:10240'],
            'account_id' => ['required', 'uuid', 'exists:accounts,id'],
            'bank' => ['nullable', 'string', 'in:universal,optima,mbank,demir'],
            'column_date' => ['nullable', 'integer'],
            'column_amount' => ['nullable', 'integer'],
            'column_description' => ['nullable', 'integer'],
            'column_type' => ['nullable', 'integer'],
            'column_income' => ['nullable', 'integer'],
            'column_expense' => ['nullable', 'integer'],
        ];
    }
}
