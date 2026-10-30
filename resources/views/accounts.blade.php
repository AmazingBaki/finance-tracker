@extends('layouts.app')

@section('title', 'Управление счетами')

@section('content')
<div class="space-y-6" x-data="{
    name: '{{ old('name', '') }}',
    existingNames: {{ json_encode($accounts->pluck('name')->map(fn($n) => mb_strtolower(trim($n)))->values()) }},
    allowDuplicate: {{ old('allow_duplicate') ? 'true' : 'false' }},
    get isDuplicate() {
        if (!this.name || this.name.trim() === '') return false;
        return this.existingNames.includes(this.name.trim().toLowerCase());
    }
}">

    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-2xl font-bold text-white flex items-center gap-2">
                <span>💳</span>
                <span>Мои счета</span>
            </h1>
            <p class="text-sm text-slate-400 mt-1">Управляйте банковскими картами, наличными и электронными кошельками</p>
        </div>
    </div>

    <!-- Duplicate Warning Banner if session has it -->
    @if(session('duplicate_warning'))
        <div class="p-4 rounded-xl bg-amber-500/20 border border-amber-500/40 text-amber-200 flex items-start gap-3">
            <span class="text-2xl">⚠️</span>
            <div>
                <div class="font-bold">Предупреждение о дубликате названия:</div>
                <div class="text-sm mt-0.5">{{ session('duplicate_warning') }}</div>
            </div>
        </div>
    @endif

    <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">

        <!-- Left: Accounts List -->
        <div class="lg:col-span-7 space-y-4">
            <h2 class="text-base font-semibold text-slate-300">Список активных счетов ({{ $accounts->where('is_archived', false)->count() }})</h2>

            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                @forelse($accounts as $acc)
                    <div class="bg-slate-800/80 border rounded-2xl p-5 shadow-sm relative overflow-hidden transition hover:border-slate-600 {{ $acc->is_archived ? 'opacity-60 border-slate-800' : 'border-slate-700/60' }}">
                        <!-- Colored top accent -->
                        <div class="absolute top-0 left-0 right-0 h-1" style="background-color: {{ $acc->color ?? '#3B82F6' }}"></div>

                        <div class="flex items-start justify-between mb-3">
                            <div class="flex items-center gap-3">
                                @if($acc->bankLogo)
                                    <div class="w-10 h-10 rounded-xl bg-slate-900 border border-slate-700 p-1.5 flex items-center justify-center">
                                        <img src="{{ $acc->bankLogo->logo_url }}" alt="{{ $acc->bankLogo->name }}" class="max-w-full max-h-full object-contain">
                                    </div>
                                @else
                                    <div class="w-10 h-10 rounded-xl flex items-center justify-center text-lg font-bold" style="background-color: {{ $acc->color ?? '#3B82F6' }}22; color: {{ $acc->color ?? '#3B82F6' }}">
                                        💳
                                    </div>
                                @endif
                                <div>
                                    <div class="font-bold text-white text-base flex items-center gap-1.5">
                                        <span>{{ $acc->name }}</span>
                                        @if($acc->is_archived)
                                            <span class="text-[10px] px-1.5 py-0.5 bg-slate-700 text-slate-300 rounded">Архив</span>
                                        @endif
                                    </div>
                                    <div class="text-xs text-slate-400 capitalize">
                                        {{ str_replace('_', ' ', $acc->type) }}
                                        @if($acc->bankLogo) &bull; {{ $acc->bankLogo->name }} @endif
                                    </div>
                                </div>
                            </div>

                            <form method="POST" action="{{ route('accounts.destroy', $acc->id) }}" onsubmit="return confirm('Вы уверены, что хотите удалить или архивировать этот счёт?');">
                                @csrf
                                @method('DELETE')
                                <button type="submit" class="text-slate-500 hover:text-rose-400 p-1 text-sm transition" title="Удалить">
                                    🗑️
                                </button>
                            </form>
                        </div>

                        <div class="mt-4 pt-3 border-t border-slate-700/40 flex items-baseline justify-between">
                            <span class="text-xs text-slate-400">Текущий остаток</span>
                            <span class="text-xl font-extrabold text-emerald-400">
                                {{ number_format($acc->current_balance, 2, '.', ' ') }} <span class="text-sm font-semibold text-slate-300">{{ $acc->currency?->symbol }}</span>
                            </span>
                        </div>
                    </div>
                @empty
                    <div class="col-span-2 py-12 text-center text-slate-500 bg-slate-800/40 rounded-2xl border border-slate-800">
                        <div class="text-4xl mb-2">💳</div>
                        <p class="text-sm">У вас пока нет созданных счетов. Создайте первый справа!</p>
                    </div>
                @endforelse
            </div>
        </div>

        <!-- Right: Create Account Form -->
        <div class="lg:col-span-5 bg-slate-800/80 border border-slate-700/60 rounded-2xl p-6 shadow-md h-fit">
            <h2 class="text-lg font-bold text-white mb-4 flex items-center gap-2">
                <span>➕</span>
                <span>Создать новый счёт</span>
            </h2>

            <form method="POST" action="{{ route('accounts.store') }}" class="space-y-4">
                @csrf

                <!-- Account Name with Duplicate Warning -->
                <div>
                    <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Название счёта</label>
                    <input type="text" name="name" x-model="name" required value="{{ old('name') }}"
                        class="w-full px-4 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-emerald-500 transition"
                        placeholder="Например: MBank, Kaspi Gold, Кошелек..."
                        autocomplete="off">

                    <!-- Live Duplicate Name Warning Box -->
                    <div x-show="isDuplicate" x-cloak class="mt-2.5 p-3 rounded-xl bg-amber-500/15 border border-amber-500/40 text-amber-300 text-xs flex flex-col gap-2">
                        <div class="flex items-start gap-2">
                            <span class="text-base">⚠️</span>
                            <span><strong>Внимание:</strong> Счёт с названием «<span x-text="name" class="font-bold underline"></span>» уже есть в вашем списке!</span>
                        </div>
                        <label class="flex items-center gap-2 cursor-pointer text-white font-medium pl-6">
                            <input type="checkbox" name="allow_duplicate" value="1" x-model="allowDuplicate"
                                class="rounded bg-slate-900 border-slate-700 text-amber-500 focus:ring-amber-500">
                            <span>Разрешить создание дубликата (с одинаковым названием)</span>
                        </label>
                    </div>

                    @error('name')
                        <p class="text-xs text-rose-400 mt-1">{{ $message }}</p>
                    @enderror
                </div>

                <!-- Bank Logo Selector -->
                <div>
                    <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Логотип банка (необязательно)</label>
                    <select name="bank_logo_id"
                        class="w-full px-4 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white focus:outline-none focus:ring-2 focus:ring-emerald-500 transition">
                        <option value="">Без привязки к банку (стандартная иконка)</option>
                        @foreach($bankLogos as $logo)
                            <option value="{{ $logo->id }}" {{ old('bank_logo_id') == $logo->id ? 'selected' : '' }}>
                                {{ $logo->name }}
                            </option>
                        @endforeach
                    </select>
                </div>

                <!-- Account Type -->
                <div>
                    <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Тип счёта</label>
                    <select name="type" required
                        class="w-full px-4 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white focus:outline-none focus:ring-2 focus:ring-emerald-500 transition">
                        <option value="bank_card" {{ old('type') == 'bank_card' ? 'selected' : '' }}>Банковская карта</option>
                        <option value="cash" {{ old('type') == 'cash' ? 'selected' : '' }}>Наличные</option>
                        <option value="bank_account" {{ old('type') == 'bank_account' ? 'selected' : '' }}>Банковский расчётный счёт</option>
                        <option value="deposit" {{ old('type') == 'deposit' ? 'selected' : '' }}>Депозит / Вклад</option>
                        <option value="credit_card" {{ old('type') == 'credit_card' ? 'selected' : '' }}>Кредитная карта</option>
                        <option value="electronic_wallet" {{ old('type') == 'electronic_wallet' ? 'selected' : '' }}>Электронный кошелек</option>
                        <option value="investment" {{ old('type') == 'investment' ? 'selected' : '' }}>Инвестиционный счёт</option>
                    </select>
                </div>

                <!-- Currency & Initial Balance -->
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                        <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Валюта</label>
                        <select name="currency_id" required
                            class="w-full px-3 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white text-sm focus:outline-none focus:ring-2 focus:ring-emerald-500 transition">
                            @foreach($currencies as $c)
                                <option value="{{ $c->id }}" {{ $c->code === 'KGS' ? 'selected' : '' }}>
                                    {{ $c->code }} ({{ $c->symbol }})
                                </option>
                            @endforeach
                        </select>
                    </div>

                    <div>
                        <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Начальный остаток</label>
                        <input type="number" step="0.01" name="initial_balance" required value="{{ old('initial_balance', '0.00') }}"
                            class="w-full px-3 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white text-sm font-semibold focus:outline-none focus:ring-2 focus:ring-emerald-500 transition">
                    </div>
                </div>

                <!-- Color Picker -->
                <div>
                    <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Цветовая метка</label>
                    <div class="flex items-center gap-3">
                        <input type="color" name="color" value="{{ old('color', '#10B981') }}"
                            class="w-10 h-10 rounded-xl cursor-pointer bg-slate-900 border border-slate-700 p-0.5">
                        <span class="text-xs text-slate-400">Цвет карточки счёта</span>
                    </div>
                </div>

                <button type="submit"
                    class="w-full mt-3 py-3 px-4 bg-emerald-500 hover:bg-emerald-400 text-slate-950 font-bold rounded-xl shadow-lg shadow-emerald-500/20 transition transform active:scale-[0.99] flex items-center justify-center gap-2">
                    <span>💳 Создать счёт</span>
                </button>
            </form>
        </div>

    </div>

</div>
@endsection

