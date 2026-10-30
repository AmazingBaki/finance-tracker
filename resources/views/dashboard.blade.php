@extends('layouts.app')

@section('title', 'Дашборд и Затраты')

@section('content')
<div class="space-y-6">

    <!-- Top Stats -->
    <div class="grid grid-cols-1 md:grid-cols-3 gap-5">
        <!-- Total Balance -->
        <div class="bg-slate-800/80 border border-slate-700/60 rounded-2xl p-5 shadow-sm">
            <div class="flex items-center justify-between text-slate-400 text-sm mb-1">
                <span>Общий баланс</span>
                <span class="p-2 rounded-lg bg-emerald-500/10 text-emerald-400">💳</span>
            </div>
            <div class="text-3xl font-extrabold text-white">
                {{ number_format($totalBalance, 2, '.', ' ') }} <span class="text-emerald-400 text-xl">{{ $baseCurrencySymbol }}</span>
            </div>
            <div class="text-xs text-slate-500 mt-2">
                Счетов включено в баланс: {{ $accounts->where('include_in_total', true)->count() }}
            </div>
        </div>

        <!-- Month Expenses -->
        <div class="bg-slate-800/80 border border-slate-700/60 rounded-2xl p-5 shadow-sm">
            <div class="flex items-center justify-between text-slate-400 text-sm mb-1">
                <span>Расходы в этом месяце</span>
                <span class="p-2 rounded-lg bg-rose-500/10 text-rose-400">📉</span>
            </div>
            <div class="text-3xl font-extrabold text-rose-400">
                -{{ number_format($monthlyExpenses, 2, '.', ' ') }} <span class="text-slate-400 text-xl">{{ $baseCurrencySymbol }}</span>
            </div>
            <div class="text-xs text-slate-500 mt-2">
                За {{ now()->translatedFormat('F Y') }}
            </div>
        </div>

        <!-- Month Income -->
        <div class="bg-slate-800/80 border border-slate-700/60 rounded-2xl p-5 shadow-sm">
            <div class="flex items-center justify-between text-slate-400 text-sm mb-1">
                <span>Доходы в этом месяце</span>
                <span class="p-2 rounded-lg bg-emerald-500/10 text-emerald-400">📈</span>
            </div>
            <div class="text-3xl font-extrabold text-emerald-400">
                +{{ number_format($monthlyIncomes, 2, '.', ' ') }} <span class="text-slate-400 text-xl">{{ $baseCurrencySymbol }}</span>
            </div>
            <div class="text-xs text-slate-500 mt-2">
                За {{ now()->translatedFormat('F Y') }}
            </div>
        </div>
    </div>

    <!-- Main Grid: Add Transaction Form & Recent Transactions -->
    <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">

        <!-- Left: Quick Add Transaction Form -->
        <div class="lg:col-span-5 bg-slate-800/80 border border-slate-700/60 rounded-2xl p-6 shadow-md h-fit" x-data="{ type: 'expense' }">
            <h2 class="text-lg font-bold text-white mb-4 flex items-center gap-2">
                <span>✍️</span>
                <span>Записать операцию</span>
            </h2>

            @if($accounts->isEmpty())
                <div class="p-4 rounded-xl bg-amber-500/15 border border-amber-500/30 text-amber-300 text-sm mb-4">
                    ⚠️ У вас пока нет счетов. Пожалуйста, сначала <a href="{{ route('accounts.index') }}" class="underline font-semibold">создайте счёт</a>.
                </div>
            @else
                <form method="POST" action="{{ route('transactions.store') }}" class="space-y-4">
                    @csrf

                    <!-- Type Switcher -->
                    <div class="grid grid-cols-2 gap-2 p-1 bg-slate-900 rounded-xl border border-slate-700">
                        <button type="button" @click="type = 'expense'"
                            :class="type === 'expense' ? 'bg-rose-500/20 text-rose-300 border border-rose-500/40 font-bold' : 'text-slate-400 hover:text-white'"
                            class="py-2 text-sm rounded-lg transition text-center">
                            🔴 Расход
                        </button>
                        <button type="button" @click="type = 'income'"
                            :class="type === 'income' ? 'bg-emerald-500/20 text-emerald-300 border border-emerald-500/40 font-bold' : 'text-slate-400 hover:text-white'"
                            class="py-2 text-sm rounded-lg transition text-center">
                            🟢 Доход
                        </button>
                    </div>
                    <input type="hidden" name="type" :value="type">

                    <!-- Amount -->
                    <div>
                        <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Сумма</label>
                        <div class="relative">
                            <input type="number" step="0.01" min="0.01" name="amount" required value="{{ old('amount') }}"
                                class="w-full px-4 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white text-lg font-bold placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-emerald-500 transition"
                                placeholder="0.00">
                        </div>
                        @error('amount')
                            <p class="text-xs text-rose-400 mt-1">{{ $message }}</p>
                        @enderror
                    </div>

                    <!-- Account Selection -->
                    <div>
                        <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Счёт списания / пополнения</label>
                        <select name="account_id" required
                            class="w-full px-4 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white focus:outline-none focus:ring-2 focus:ring-emerald-500 transition">
                            @foreach($accounts as $acc)
                                <option value="{{ $acc->id }}">
                                    {{ $acc->name }} ({{ number_format($acc->current_balance, 2, '.', ' ') }} {{ $acc->currency?->symbol }})
                                </option>
                            @endforeach
                        </select>
                        @error('account_id')
                            <p class="text-xs text-rose-400 mt-1">{{ $message }}</p>
                        @enderror
                    </div>

                    <!-- Category Selection -->
                    <div>
                        <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Категория</label>
                        <select name="category_id" required
                            class="w-full px-4 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white focus:outline-none focus:ring-2 focus:ring-emerald-500 transition">
                            @foreach($categories as $cat)
                                <option value="{{ $cat->id }}" x-show="type === '{{ $cat->type }}'">
                                    {{ $cat->type === 'expense' ? '🔴' : '🟢' }} {{ $cat->name }}
                                    @if($cat->bankLogo) [{{ $cat->bankLogo->name }}] @endif
                                </option>
                            @endforeach
                        </select>
                        @error('category_id')
                            <p class="text-xs text-rose-400 mt-1">{{ $message }}</p>
                        @enderror
                    </div>

                    <!-- Date & Note -->
                    <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                        <div>
                            <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Дата</label>
                            <input type="date" name="transaction_date" required value="{{ old('transaction_date', date('Y-m-d')) }}"
                                class="w-full px-3 py-2 rounded-xl bg-slate-900/90 border border-slate-700 text-white text-sm focus:outline-none focus:ring-2 focus:ring-emerald-500 transition">
                        </div>
                        <div>
                            <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Заметка / Описание</label>
                            <input type="text" name="note" value="{{ old('note') }}"
                                class="w-full px-3 py-2 rounded-xl bg-slate-900/90 border border-slate-700 text-white text-sm placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-emerald-500 transition"
                                placeholder="Кофе, такси, зарплата...">
                        </div>
                    </div>

                    <button type="submit"
                        class="w-full mt-2 py-3 px-4 bg-emerald-500 hover:bg-emerald-400 text-slate-950 font-bold rounded-xl shadow-lg shadow-emerald-500/20 transition transform active:scale-[0.99] flex items-center justify-center gap-2">
                        <span>➕ Записать в бюджет</span>
                    </button>
                </form>
            @endif

            <!-- Mini Accounts Overview -->
            <div class="mt-6 pt-5 border-t border-slate-700/60">
                <div class="flex items-center justify-between mb-3">
                    <span class="text-xs font-semibold text-slate-400 uppercase tracking-wider">Мои счета</span>
                    <a href="{{ route('accounts.index') }}" class="text-xs text-emerald-400 hover:underline">Управление счетами &rarr;</a>
                </div>
                <div class="space-y-2 max-h-48 overflow-y-auto pr-1">
                    @forelse($accounts as $acc)
                        <div class="flex items-center justify-between p-2.5 rounded-xl bg-slate-900/60 border border-slate-800 text-sm">
                            <div class="flex items-center gap-2.5">
                                @if($acc->bankLogo)
                                    <img src="{{ $acc->bankLogo->logo_url }}" alt="{{ $acc->bankLogo->name }}" class="w-5 h-5 rounded object-contain bg-white/10 p-0.5">
                                @else
                                    <span class="w-3 h-3 rounded-full" style="background-color: {{ $acc->color ?? '#3B82F6' }}"></span>
                                @endif
                                <span class="font-medium text-slate-200">{{ $acc->name }}</span>
                            </div>
                            <span class="font-semibold text-white">
                                {{ number_format($acc->current_balance, 2, '.', ' ') }} {{ $acc->currency?->symbol }}
                            </span>
                        </div>
                    @empty
                        <div class="text-xs text-slate-500 text-center py-2">Счетов пока нет</div>
                    @endforelse
                </div>
            </div>
        </div>

        <!-- Right: Recent Transactions List -->
        <div class="lg:col-span-7 bg-slate-800/80 border border-slate-700/60 rounded-2xl p-6 shadow-md">
            <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 mb-6">
                <h2 class="text-lg font-bold text-white flex items-center gap-2">
                    <span>📋</span>
                    <span>История операций</span>
                </h2>

                <!-- Filters -->
                <div class="flex items-center gap-2">
                    <a href="{{ route('dashboard') }}" class="px-2.5 py-1 text-xs rounded-lg font-medium transition {{ !request('type') ? 'bg-slate-700 text-white' : 'text-slate-400 hover:text-white' }}">Все</a>
                    <a href="{{ route('dashboard', ['type' => 'expense']) }}" class="px-2.5 py-1 text-xs rounded-lg font-medium transition {{ request('type') === 'expense' ? 'bg-rose-500/20 text-rose-300 border border-rose-500/30' : 'text-slate-400 hover:text-white' }}">Расходы</a>
                    <a href="{{ route('dashboard', ['type' => 'income']) }}" class="px-2.5 py-1 text-xs rounded-lg font-medium transition {{ request('type') === 'income' ? 'bg-emerald-500/20 text-emerald-300 border border-emerald-500/30' : 'text-slate-400 hover:text-white' }}">Доходы</a>
                </div>
            </div>

            <!-- Transactions Table -->
            @if($transactions->isEmpty())
                <div class="py-12 text-center text-slate-500">
                    <div class="text-4xl mb-2">💸</div>
                    <p class="text-sm">Транзакций пока нет. Запишите первый расход или доход слева!</p>
                </div>
            @else
                <div class="divide-y divide-slate-700/50">
                    @foreach($transactions as $tx)
                        <div class="py-3 flex items-center justify-between gap-3 hover:bg-slate-700/20 px-2 rounded-lg transition">
                            <div class="flex items-center gap-3">
                                <div class="w-10 h-10 rounded-xl flex items-center justify-center font-bold text-lg {{ $tx->type === 'expense' ? 'bg-rose-500/15 text-rose-400' : 'bg-emerald-500/15 text-emerald-400' }}">
                                    @if($tx->category?->bankLogo)
                                        <img src="{{ $tx->category->bankLogo->logo_url }}" class="w-6 h-6 object-contain">
                                    @else
                                        {{ $tx->type === 'expense' ? '↓' : '↑' }}
                                    @endif
                                </div>
                                <div>
                                    <div class="text-sm font-semibold text-white flex items-center gap-2">
                                        <span>{{ $tx->category?->name ?? 'Без категории' }}</span>
                                        @if($tx->category?->bankLogo)
                                            <span class="text-xs px-1.5 py-0.2 bg-slate-700 text-slate-300 rounded text-[10px]">{{ $tx->category->bankLogo->name }}</span>
                                        @endif
                                    </div>
                                    <div class="text-xs text-slate-400 flex items-center gap-2 mt-0.5">
                                        <span>{{ $tx->account?->name }}</span>
                                        <span>&bull;</span>
                                        <span>{{ \Carbon\Carbon::parse($tx->transaction_date)->translatedFormat('d M Y') }}</span>
                                        @if($tx->description)
                                            <span>&bull;</span>
                                            <span class="text-slate-300 italic">{{ Str::limit($tx->description, 30) }}</span>
                                        @endif
                                    </div>
                                </div>
                            </div>

                            <div class="flex items-center gap-3">
                                <span class="font-bold text-base {{ $tx->type === 'expense' ? 'text-rose-400' : 'text-emerald-400' }}">
                                    {{ $tx->type === 'expense' ? '-' : '+' }}{{ number_format($tx->amount, 2, '.', ' ') }} {{ $tx->currency?->symbol ?? 'с' }}
                                </span>
                                <form method="POST" action="{{ route('transactions.destroy', $tx->id) }}" onsubmit="return confirm('Удалить эту операцию?');">
                                    @csrf
                                    @method('DELETE')
                                    <button type="submit" class="text-slate-500 hover:text-rose-400 p-1 transition" title="Удалить">
                                        ✕
                                    </button>
                                </form>
                            </div>
                        </div>
                    @endforeach
                </div>

                <div class="mt-4">
                    {{ $transactions->links() }}
                </div>
            @endif
        </div>

    </div>

</div>
@endsection

