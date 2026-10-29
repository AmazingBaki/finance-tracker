<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreCategoryRequest extends FormRequest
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
            'type' => [$creating ? 'required' : 'sometimes', Rule::in(['income', 'expense'])],
            'parent_id' => ['nullable', 'uuid'],
            'icon' => ['nullable', 'string', 'max:64'],
            'color' => ['nullable', 'string', 'max:16'],
            'bank_logo_id' => ['nullable', 'uuid', 'exists:bank_logos,id'],
            'is_archived' => ['sometimes', 'boolean'],
        ];
    }
}
