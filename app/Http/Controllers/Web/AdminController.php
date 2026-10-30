<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\Account;
use App\Models\BankLogo;
use App\Models\Category;
use App\Models\Transaction;
use App\Models\User;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class AdminController extends Controller
{
    public function index(): View
    {
        $stats = [
            'users_count' => User::count(),
            'admins_count' => User::where('is_admin', true)->count(),
            'transactions_count' => Transaction::count(),
            'accounts_count' => Account::count(),
            'categories_count' => Category::count(),
            'bank_logos_count' => BankLogo::count(),
        ];

        $recentUsers = User::latest()->take(15)->get();

        return view('admin.index', compact('stats', 'recentUsers'));
    }

    public function toggleUserAdmin(string $id): RedirectResponse
    {
        $user = User::findOrFail($id);

        if ($user->id === auth()->id()) {
            return back()->with('error', 'Вы не можете изменить свои собственные права администратора.');
        }

        $user->update(['is_admin' => ! $user->is_admin]);

        $status = $user->is_admin ? 'назначен администратором' : 'снят с роли администратора';

        return back()->with('success', "Пользователь «{$user->name}» {$status}.");
    }

    public function categories(Request $request): View
    {
        $type = $request->input('type');

        $query = Category::query()->with('bankLogo');
        if ($type) {
            $query->where('type', $type);
        }

        $categories = $query->orderBy('is_system', 'desc')->orderBy('name')->paginate(30)->withQueryString();
        $bankLogos = BankLogo::where('is_active', true)->orderBy('name')->get();

        return view('admin.categories', compact('categories', 'bankLogos', 'type'));
    }

    public function storeCategory(Request $request): RedirectResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:100'],
            'type' => ['required', Rule::in(['expense', 'income'])],
            'icon' => ['nullable', 'string', 'max:64'],
            'color' => ['nullable', 'string', 'max:16'],
            'bank_logo_id' => ['nullable', 'uuid', 'exists:bank_logos,id'],
        ]);

        Category::create([
            'name' => $data['name'],
            'type' => $data['type'],
            'icon' => $data['icon'] ?? 'tag',
            'color' => $data['color'] ?? '#3B82F6',
            'bank_logo_id' => $data['bank_logo_id'] ?? null,
            'is_system' => true,
            'user_id' => null,
        ]);

        return back()->with('success', "Системная категория «{$data['name']}» успешно создана!");
    }

    public function updateCategory(Request $request, string $id): RedirectResponse
    {
        $category = Category::findOrFail($id);

        $data = $request->validate([
            'name' => ['required', 'string', 'max:100'],
            'type' => ['required', Rule::in(['expense', 'income'])],
            'icon' => ['nullable', 'string', 'max:64'],
            'color' => ['nullable', 'string', 'max:16'],
            'bank_logo_id' => ['nullable', 'uuid', 'exists:bank_logos,id'],
        ]);

        $category->update($data);

        return back()->with('success', "Категория «{$category->name}» успешно обновлена!");
    }

    public function destroyCategory(string $id): RedirectResponse
    {
        $category = Category::findOrFail($id);
        $category->delete();

        return back()->with('success', "Категория «{$category->name}» удалена.");
    }

    public function bankLogos(): View
    {
        $logos = BankLogo::withCount(['categories', 'accounts'])->orderBy('name')->get();

        return view('admin.bank-logos', compact('logos'));
    }

    public function storeBankLogo(Request $request): RedirectResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:100'],
            'code' => ['nullable', 'string', 'max:64', 'unique:bank_logos,code'],
            'color' => ['nullable', 'string', 'max:16'],
            'logo' => ['nullable', 'file', 'mimes:svg,png,jpg,jpeg,webp', 'max:2048'],
            'logo_url' => ['nullable', 'url', 'max:500'],
        ]);

        $logoPath = $data['logo_url'] ?? null;

        if ($request->hasFile('logo')) {
            $file = $request->file('logo');
            $filename = Str::slug($data['name']).'-'.time().'.'.$file->getClientOriginalExtension();
            $logoPath = $file->storeAs('bank_logos', $filename, 'public');
        }

        if (empty($logoPath)) {
            return back()->withErrors(['logo' => 'Пожалуйста, загрузите файл логотипа или укажите ссылку на логотип.'])->withInput();
        }

        BankLogo::create([
            'name' => $data['name'],
            'code' => $data['code'] ?? Str::slug($data['name']),
            'color' => $data['color'] ?? '#3B82F6',
            'logo_path' => $logoPath,
            'is_active' => true,
        ]);

        return back()->with('success', "Логотип банка «{$data['name']}» успешно добавлен!");
    }

    public function destroyBankLogo(string $id): RedirectResponse
    {
        $logo = BankLogo::findOrFail($id);

        if ($logo->logo_path && ! str_starts_with($logo->logo_path, 'http')) {
            Storage::disk('public')->delete($logo->logo_path);
        }

        $logo->delete();

        return back()->with('success', "Логотип «{$logo->name}» успешно удален.");
    }
}

