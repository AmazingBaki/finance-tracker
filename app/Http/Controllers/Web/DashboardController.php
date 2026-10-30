<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\Account;
use App\Models\BankLogo;
use App\Models\Category;
use App\Models\Currency;
use App\Models\Transaction;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\View\View;

class DashboardController extends Controller
{
    public function index(Request $request): View
    {
        $user = $request->user();

        $accounts = Account::query()
            ->where('user_id', $user->id)
            ->where('is_archived', false)
            ->with(['currency', 'bankLogo'])
            ->orderBy('name')
            ->get();

        $categories = Category::query()
            ->where(fn ($q) => $q->whereNull('user_id')->orWhere('user_id', $user->id))
            ->where('is_archived', false)
            ->with('bankLogo')
            ->orderBy('type')
            ->orderBy('name')
            ->get();

        $bankLogos = BankLogo::query()
            ->where('is_active', true)
            ->orderBy('name')
            ->get();

        $currencies = Currency::query()
            ->where('is_active', true)
            ->get();

        $query = Transaction::query()
            ->where('user_id', $user->id)
            ->with(['account', 'category.bankLogo', 'currency']);

        if ($request->filled('type')) {
            $query->where('type', $request->input('type'));
        }

        if ($request->filled('account_id')) {
            $query->where('account_id', $request->input('account_id'));
        }

        if ($request->filled('category_id')) {
            $query->where('category_id', $request->input('category_id'));
        }

        $transactions = $query->orderByDesc('transaction_date')
            ->orderByDesc('created_at')
            ->paginate(20)
            ->withQueryString();

        $now = Carbon::now();
        $startOfMonth = $now->copy()->startOfMonth();
        $endOfMonth = $now->copy()->endOfMonth();

        $monthlyExpenses = (float) Transaction::query()
            ->where('user_id', $user->id)
            ->where('type', 'expense')
            ->whereBetween('transaction_date', [$startOfMonth, $endOfMonth])
            ->sum('amount');

        $monthlyIncomes = (float) Transaction::query()
            ->where('user_id', $user->id)
            ->where('type', 'income')
            ->whereBetween('transaction_date', [$startOfMonth, $endOfMonth])
            ->sum('amount');

        $totalBalance = (float) $accounts->where('include_in_total', true)->sum('current_balance');
        $baseCurrencySymbol = $user->baseCurrency?->symbol ?? 'с';

        return view('dashboard', compact(
            'user',
            'accounts',
            'categories',
            'bankLogos',
            'currencies',
            'transactions',
            'monthlyExpenses',
            'monthlyIncomes',
            'totalBalance',
            'baseCurrencySymbol'
        ));
    }
}

