<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\Account;
use App\Models\BankLogo;
use App\Models\Currency;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class AccountController extends Controller
{
    public function index(Request $request): View
    {
        $user = $request->user();

        $accounts = Account::query()
            ->where('user_id', $user->id)
            ->with(['currency', 'bankLogo'])
            ->withCount('transactions')
            ->orderBy('is_archived')
            ->orderBy('name')
            ->get();

        $currencies = Currency::query()->where('is_active', true)->get();
        $bankLogos = BankLogo::query()->where('is_active', true)->orderBy('name')->get();

        return view('accounts', compact('user', 'accounts', 'currencies', 'bankLogos'));
    }

    public function store(Request $request): RedirectResponse
    {
        $user = $request->user();

        $data = $request->validate([
            'name' => ['required', 'string', 'max:100'],
            'type' => ['required', Rule::in(['cash', 'bank_card', 'bank_account', 'deposit', 'credit_card', 'electronic_wallet', 'investment'])],
            'currency_id' => ['required', 'uuid', 'exists:currencies,id'],
            'initial_balance' => ['required', 'numeric'],
            'color' => ['nullable', 'string', 'max:16'],
            'bank_logo_id' => ['nullable', 'uuid', 'exists:bank_logos,id'],
            'allow_duplicate' => ['nullable', 'boolean'],
        ]);

        $name = trim($data['name']);
        $allowDuplicate = $request->boolean('allow_duplicate');

        // Проверка на дубликат названия счёта
        $duplicateExists = Account::query()
            ->where('user_id', $user->id)
            ->whereRaw('LOWER(TRIM(name)) = ?', [mb_strtolower($name)])
            ->exists();

        if ($duplicateExists && ! $allowDuplicate) {
            return redirect()->back()
                ->withInput()
                ->with('duplicate_warning', "Внимание! Счёт с названием «{$name}» уже существует. Если вы действительно хотите создать счёт с таким же названием, отметьте галочку подтверждения ниже.");
        }

        $account = Account::create([
            'user_id' => $user->id,
            'name' => $name,
            'type' => $data['type'],
            'currency_id' => $data['currency_id'],
            'initial_balance' => $data['initial_balance'],
            'current_balance' => $data['initial_balance'],
            'color' => $data['color'] ?? '#3B82F6',
            'bank_logo_id' => $data['bank_logo_id'] ?? null,
            'include_in_total' => true,
        ]);

        return redirect('/accounts')->with('success', "Счёт «{$account->name}» успешно создан!");
    }

    public function destroy(Request $request, string $id): RedirectResponse
    {
        $user = $request->user();
        $account = Account::query()->where('user_id', $user->id)->findOrFail($id);

        if ($account->transactions()->exists()) {
            $account->update(['is_archived' => true]);

            return redirect()->back()->with('info', 'По счёту есть операции, поэтому он был отправлен в архив.');
        }

        $account->forceDelete();

        return redirect()->back()->with('success', 'Счёт успешно удалён.');
    }
}
