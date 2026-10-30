@extends('layouts.app')

@section('title', 'Дашборд и Затраты')

@section('content')
<div class="space-y-6">

    <!-- Top Stats -->
    <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
        <!-- Total Balance -->
        <div class="bg-card border border-borderSubtle rounded-2xl p-5">
            <div class="flex items-center justify-between text-inkMuted text-xs font-medium uppercase tracking-wider mb-2">
                <span>Общий баланс</span>
                <span class="w-8 h-8 rounded-lg bg-surfaceElevated flex items-center justify-center text-emeraldBrand border border-borderSubtle">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 10h18M7 15h1m4 0h1m-7 4h12a3 3 0 003-3V8a3 3 0 00-3-3H6a3 3 0 00-3 3v8a3 3 0 003 3z" />
                    </svg>
                </span>
            </div>
            <div class="text-3xl font-bold text-white tracking-tight">
                {{ number_format($totalBalance, 2, '.', ' ') }} <span class="text-emeraldBrand text-xl font-semibold">{{ $baseCurrencySymbol }}</span>
            </div>
            <div class="text-xs text-inkMuted mt-2 flex items-center gap-1.5">
                <span>Счетов в расчете:</span>
                <span class="text-white font-medium">{{ $accounts->where('include_in_total', true)->count() }}</span>
            </div>
        </div>

        <!-- Month Expenses -->
        <div class="bg-card border border-borderSubtle rounded-2xl p-5">
            <div class="flex items-center justify-between text-inkMuted text-xs font-medium uppercase tracking-wider mb-2">
                <span>Расходы за месяц</span>
                <span class="w-8 h-8 rounded-lg bg-surfaceElevated flex items-center justify-center text-dangerRed border border-borderSubtle">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 9V7a2 2 0 00-2-2H5a2 2 0 00-2 2v6a2 2 0 002 2h2m2 4h10a2 2 0 002-2v-6a2 2 0 00-2-2H9a2 2 0 00-2 2v6a2 2 0 002 2zm7-5a2 2 0 11-4 0 2 2 0 014 0z" />
                    </svg>
                </span>
            </div>
            <div class="text-3xl font-bold text-dangerRed tracking-tight">
                -{{ number_format($monthlyExpenses, 2, '.', ' ') }} <span class="text-inkMuted text-xl font-semibold">{{ $baseCurrencySymbol }}</span>
            </div>
            <div class="text-xs text-inkMuted mt-2">
                {{ now()->translatedFormat('F Y') }}
            </div>
        </div>

        <!-- Month Income -->
        <div class="bg-card border border-borderSubtle rounded-2xl p-5">
            <div class="flex items-center justify-between text-inkMuted text-xs font-medium uppercase tracking-wider mb-2">
                <span>Доходы за месяц</span>
                <span class="w-8 h-8 rounded-lg bg-surfaceElevated flex items-center justify-center text-emeraldBrand border border-borderSubtle">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4v16m8-8H4" />
                    </svg>
                </span>
            </div>
            <div class="text-3xl font-bold text-emeraldBrand tracking-tight">
                +{{ number_format($monthlyIncomes, 2, '.', ' ') }} <span class="text-inkMuted text-xl font-semibold">{{ $baseCurrencySymbol }}</span>
            </div>
            <div class="text-xs text-inkMuted mt-2">
                {{ now()->translatedFormat('F Y') }}
            </div>
        </div>
    </div>

    <!-- Main Grid: Add Transaction Form & Recent Transactions -->
    <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">

        <!-- Left: Quick Add Transaction Form -->
        <div class="lg:col-span-5 bg-card border border-borderSubtle rounded-2xl p-6 h-fit" x-data="{ type: 'expense' }">
            <div class="flex items-center justify-between mb-5">
                <h2 class="text-base font-bold text-white tracking-tight flex items-center gap-2">
                    <svg class="w-5 h-5 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M11 5H6a2 2 0 00-2 2v11a2 2 0 002 2h11a2 2 0 002-2v-5m-1.414-9.414a2 2 0 112.828 2.828L11.828 15H9v-2.828l8.586-8.586z" />
                    </svg>
                    <span>Новая операция</span>
                </h2>
            </div>

            @if($accounts->isEmpty())
                <div class="p-4 rounded-xl bg-surfaceElevated border border-amber-500/30 text-amber-300 text-sm mb-4">
                    У вас пока нет счетов. Пожалуйста, сначала <a href="{{ route('accounts.index') }}" class="underline font-semibold text-white">создайте счёт</a>.
                </div>
            @else
                <form method="POST" action="{{ route('transactions.store') }}" class="space-y-4">
                    @csrf

                    <!-- Type Switcher (Segmented Control matching mobile) -->
                    <div class="grid grid-cols-2 gap-1.5 p-1 bg-canvas rounded-xl border border-borderSubtle">
                        <button type="button" @click="type = 'expense'"
                            :class="type === 'expense' ? 'bg-dangerRed text-white font-semibold' : 'text-inkMuted hover:text-white font-medium'"
                            class="py-2 text-sm rounded-lg transition text-center flex items-center justify-center gap-1.5">
                            <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 13l-5 5m0 0l-5-5m5 5V6" />
                            </svg>
                            Расход
                        </button>
                        <button type="button" @click="type = 'income'"
                            :class="type === 'income' ? 'bg-emeraldBrand text-white font-semibold' : 'text-inkMuted hover:text-white font-medium'"
                            class="py-2 text-sm rounded-lg transition text-center flex items-center justify-center gap-1.5">
                            <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M7 11l5-5m0 0l5 5m-5-5v12" />
                            </svg>
                            Доход
                        </button>
                    </div>
                    <input type="hidden" name="type" :value="type">

                    <!-- Amount -->
                    <div>
                        <label class="block text-xs font-medium text-inkMuted mb-1.5">Сумма</label>
                        <div class="relative">
                            <input type="number" step="0.01" min="0.01" name="amount" required value="{{ old('amount') }}"
                                class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-xl font-bold placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition"
                                placeholder="0.00">
                        </div>
                        @error('amount')
                            <p class="text-xs text-dangerRed mt-1">{{ $message }}</p>
                        @enderror
                    </div>

                    <!-- Account Selection -->
                    <div>
                        <label class="block text-xs font-medium text-inkMuted mb-1.5">Счёт</label>
                        <select name="account_id" required
                            class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm focus:outline-none focus:border-emeraldBrand transition">
                            @foreach($accounts as $acc)
                                <option value="{{ $acc->id }}">
                                    {{ $acc->name }} ({{ number_format($acc->current_balance, 2, '.', ' ') }} {{ $acc->currency?->symbol }})
                                </option>
                            @endforeach
                        </select>
                        @error('account_id')
                            <p class="text-xs text-dangerRed mt-1">{{ $message }}</p>
                        @enderror
                    </div>

                    <!-- Category Selection -->
                    <div>
                        <label class="block text-xs font-medium text-inkMuted mb-1.5">Категория</label>
                        <select name="category_id" required
                            class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm focus:outline-none focus:border-emeraldBrand transition">
                            @foreach($categories as $cat)
                                <option value="{{ $cat->id }}" x-show="type === '{{ $cat->type }}'">
                                    {{ $cat->name }}
                                    @if($cat->bankLogo) ({{ $cat->bankLogo->name }}) @endif
                                </option>
                            @endforeach
                        </select>
                        @error('category_id')
                            <p class="text-xs text-dangerRed mt-1">{{ $message }}</p>
                        @enderror
                    </div>

                    <!-- Date & Note -->
                    <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                        <div>
                            <label class="block text-xs font-medium text-inkMuted mb-1.5">Дата</label>
                            <input type="date" name="transaction_date" required value="{{ old('transaction_date', date('Y-m-d')) }}"
                                class="w-full px-3 py-2 rounded-xl bg-canvas border border-borderSubtle text-white text-sm focus:outline-none focus:border-emeraldBrand transition">
                        </div>
                        <div>
                            <label class="block text-xs font-medium text-inkMuted mb-1.5">Описание</label>
                            <input type="text" name="note" value="{{ old('note') }}"
                                class="w-full px-3 py-2 rounded-xl bg-canvas border border-borderSubtle text-white text-sm placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition"
                                placeholder="Комментарий">
                        </div>
                    </div>

                    <button type="submit"
                        class="w-full mt-2 py-3 px-4 bg-emeraldBrand hover:bg-emeraldHover text-white font-semibold rounded-xl transition flex items-center justify-center gap-2">
                        <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 6v6m0 0v6m0-6h6m-6 0H6" />
                        </svg>
                        <span>Сохранить операцию</span>
                    </button>
                </form>
            @endif

            <!-- Mini Accounts Overview -->
            <div class="mt-6 pt-5 border-t border-borderSubtle">
                <div class="flex items-center justify-between mb-3">
                    <span class="text-xs font-medium text-inkMuted uppercase tracking-wider">Мои счета</span>
                    <a href="{{ route('accounts.index') }}" class="text-xs text-emeraldBrand hover:underline font-medium">Все счета &rarr;</a>
                </div>
                <div class="space-y-2 max-h-48 overflow-y-auto pr-1">
                    @forelse($accounts as $acc)
                        <div class="flex items-center justify-between p-2.5 rounded-xl bg-surfaceElevated border border-borderSubtle text-sm">
                            <div class="flex items-center gap-2.5">
                                @if($acc->bankLogo)
                                    <img src="{{ $acc->bankLogo->logo_url }}" alt="{{ $acc->bankLogo->name }}" class="w-5 h-5 rounded object-contain bg-white/10 p-0.5">
                                @else
                                    <span class="w-2.5 h-2.5 rounded-full" style="background-color: {{ $acc->color ?? '#00A389' }}"></span>
                                @endif
                                <span class="font-medium text-white">{{ $acc->name }}</span>
                            </div>
                            <span class="font-semibold text-white">
                                {{ number_format($acc->current_balance, 2, '.', ' ') }} {{ $acc->currency?->symbol }}
                            </span>
                        </div>
                    @empty
                        <div class="text-xs text-inkMuted text-center py-2">Счетов пока нет</div>
                    @endforelse
                </div>
            </div>
        </div>

        <!-- Right: Recent Transactions List -->
        <div class="lg:col-span-7 bg-card border border-borderSubtle rounded-2xl p-6">
            <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 mb-6">
                <h2 class="text-base font-bold text-white tracking-tight flex items-center gap-2">
                    <svg class="w-5 h-5 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5H7a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2V7a2 2 0 00-2-2h-2M9 5a2 2 0 002 2h2a2 2 0 002-2M9 5a2 2 0 012-2h2a2 2 0 012 2" />
                    </svg>
                    <span>История операций</span>
                </h2>

                <!-- Filters -->
                <div class="flex items-center gap-1.5 p-1 bg-canvas rounded-xl border border-borderSubtle">
                    <a href="{{ route('dashboard') }}" class="px-3 py-1 text-xs rounded-lg font-medium transition {{ !request('type') ? 'bg-surfaceElevated text-white' : 'text-inkMuted hover:text-white' }}">Все</a>
                    <a href="{{ route('dashboard', ['type' => 'expense']) }}" class="px-3 py-1 text-xs rounded-lg font-medium transition {{ request('type') === 'expense' ? 'bg-dangerRed/15 text-dangerRed font-semibold' : 'text-inkMuted hover:text-white' }}">Расходы</a>
                    <a href="{{ route('dashboard', ['type' => 'income']) }}" class="px-3 py-1 text-xs rounded-lg font-medium transition {{ request('type') === 'income' ? 'bg-emeraldBrand/15 text-emeraldBrand font-semibold' : 'text-inkMuted hover:text-white' }}">Доходы</a>
                </div>
            </div>

            <!-- Transactions Table -->
            @if($transactions->isEmpty())
                <div class="py-16 text-center text-inkMuted">
                    <svg class="w-10 h-10 mx-auto mb-3 text-inkMuted/40" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5" d="M12 8c-1.657 0-3 .895-3 2s1.343 2 3 2 3 .895 3 2-1.343 2-3 2m0-8c1.11 0 2.08.402 2.599 1M12 8V7m0 1v8m0 0v1m0-1c-1.11 0-2.08-.402-2.599-1M21 12a9 9 0 11-18 0 9 9 0 0118 0z" />
                    </svg>
                    <p class="text-sm">Операций пока нет. Заполните форму слева для записи расхода или дохода.</p>
                </div>
            @else
                <div class="divide-y divide-borderSubtle">
                    @foreach($transactions as $tx)
                        <div class="py-3.5 flex items-center justify-between gap-3 hover:bg-surfaceElevated/50 px-2.5 rounded-xl transition">
                            <div class="flex items-center gap-3">
                                <div class="w-10 h-10 rounded-xl flex items-center justify-center font-bold text-sm {{ $tx->type === 'expense' ? 'bg-dangerRed/10 text-dangerRed' : 'bg-emeraldBrand/10 text-emeraldBrand' }}">
                                    @if($tx->category?->bankLogo)
                                        <img src="{{ $tx->category->bankLogo->logo_url }}" class="w-6 h-6 object-contain">
                                    @else
                                        @if($tx->type === 'expense')
                                            <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 13l-5 5m0 0l-5-5m5 5V6" />
                                            </svg>
                                        @else
                                            <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M7 11l5-5m0 0l5 5m-5-5v12" />
                                            </svg>
                                        @endif
                                    @endif
                                </div>
                                <div>
                                    <div class="text-sm font-semibold text-white flex items-center gap-2">
                                        <span>{{ $tx->category?->name ?? 'Без категории' }}</span>
                                        @if($tx->category?->bankLogo)
                                            <span class="text-[10px] font-medium px-1.5 py-0.5 bg-surfaceElevated text-inkMuted rounded border border-borderSubtle">{{ $tx->category->bankLogo->name }}</span>
                                        @endif
                                    </div>
                                    <div class="text-xs text-inkMuted flex items-center gap-2 mt-0.5">
                                        <span>{{ $tx->account?->name }}</span>
                                        <span>&bull;</span>
                                        <span>{{ \Carbon\Carbon::parse($tx->transaction_date)->translatedFormat('d M Y') }}</span>
                                        @if($tx->description)
                                            <span>&bull;</span>
                                            <span class="text-slate-300">{{ Str::limit($tx->description, 35) }}</span>
                                        @endif
                                    </div>
                                </div>
                            </div>

                            <div class="flex items-center gap-3">
                                <span class="font-bold text-base {{ $tx->type === 'expense' ? 'text-dangerRed' : 'text-emeraldBrand' }}">
                                    {{ $tx->type === 'expense' ? '-' : '+' }}{{ number_format($tx->amount, 2, '.', ' ') }} {{ $tx->currency?->symbol ?? 'с' }}
                                </span>
                                <form method="POST" action="{{ route('transactions.destroy', $tx->id) }}" onsubmit="return confirm('Удалить эту операцию?');">
                                    @csrf
                                    @method('DELETE')
                                    <button type="submit" class="text-inkMuted hover:text-dangerRed p-1 transition" title="Удалить">
                                        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" />
                                        </svg>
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