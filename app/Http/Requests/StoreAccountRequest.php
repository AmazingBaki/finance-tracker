<?php

namespace App\Http\Requests;

use App\Models\Account;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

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
            'bank_logo_id' => ['nullable', 'uuid', 'exists:bank_logos,id'],
            'include_in_total' => ['sometimes', 'boolean'],
            'is_archived' => ['sometimes', 'boolean'],
            'allow_duplicate' => ['sometimes', 'boolean'],
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator) {
            if ($this->has('name') && ! $this->boolean('allow_duplicate')) {
                $name = trim((string) $this->input('name'));
                $user = $this->user();
                if ($user && $name !== '') {
                    $accountId = $this->route('account');
                    $exists = Account::query()
                        ->where('user_id', $user->id)
                        ->whereRaw('LOWER(TRIM(name)) = ?', [mb_strtolower($name)])
                        ->when($accountId, fn ($q) => $q->where('id', '!=', $accountId))
                        ->exists();

                    if ($exists) {
                        $validator->errors()->add(
                            'name',
                            'Счёт с таким названием уже существует. Если вы действительно хотите создать дубликат, подтвердите создание.'
                        );
                    }
                }
            }
        });
    }
}
