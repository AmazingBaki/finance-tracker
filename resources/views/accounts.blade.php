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
            <h1 class="text-xl font-bold text-white tracking-tight flex items-center gap-2.5">
                <svg class="w-6 h-6 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 10h18M7 15h1m4 0h1m-7 4h12a3 3 0 003-3V8a3 3 0 00-3-3H6a3 3 0 00-3 3v8a3 3 0 003 3z" />
                </svg>
                <span>Мои счета</span>
            </h1>
            <p class="text-xs text-inkMuted mt-1">Банковские карты, наличные, расчетные счета и кошельки</p>
        </div>
    </div>

    <!-- Duplicate Warning Banner if session has it -->
    @if(session('duplicate_warning'))
        <div class="p-4 rounded-xl bg-card border border-amber-500/40 text-amber-300 flex items-start gap-3">
            <svg class="w-5 h-5 flex-shrink-0 text-amber-400 mt-0.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z" />
            </svg>
            <div>
                <div class="font-semibold text-white text-sm">Предупреждение о дубликате названия:</div>
                <div class="text-xs text-inkMuted mt-0.5">{{ session('duplicate_warning') }}</div>
            </div>
        </div>
    @endif

    <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">

        <!-- Left: Accounts List -->
        <div class="lg:col-span-7 space-y-4">
            <h2 class="text-sm font-semibold text-inkMuted uppercase tracking-wider">Активные счета ({{ $accounts->where('is_archived', false)->count() }})</h2>

            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                @forelse($accounts as $acc)
                    <div class="bg-card border rounded-2xl p-5 relative overflow-hidden transition hover:border-borderFocus {{ $acc->is_archived ? 'opacity-60 border-borderSubtle' : 'border-borderSubtle' }}">
                        <div class="flex items-start justify-between mb-3">
                            <div class="flex items-center gap-3">
                                @if($acc->bankLogo)
                                    <div class="w-10 h-10 rounded-xl bg-canvas border border-borderSubtle p-1.5 flex items-center justify-center">
                                        <img src="{{ $acc->bankLogo->logo_url }}" alt="{{ $acc->bankLogo->name }}" class="max-w-full max-h-full object-contain">
                                    </div>
                                @else
                                    <div class="w-10 h-10 rounded-xl bg-surfaceElevated border border-borderSubtle flex items-center justify-center text-white" style="color: {{ $acc->color ?? '#00A389' }}">
                                        <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 10h18M7 15h1m4 0h1m-7 4h12a3 3 0 003-3V8a3 3 0 00-3-3H6a3 3 0 00-3 3v8a3 3 0 003 3z" />
                                        </svg>
                                    </div>
                                @endif
                                <div>
                                    <div class="font-bold text-white text-base flex items-center gap-1.5">
                                        <span>{{ $acc->name }}</span>
                                        @if($acc->is_archived)
                                            <span class="text-[10px] px-1.5 py-0.5 bg-surfaceElevated text-inkMuted rounded border border-borderSubtle">Архив</span>
                                        @endif
                                    </div>
                                    <div class="text-xs text-inkMuted capitalize">
                                        {{ str_replace('_', ' ', $acc->type) }}
                                        @if($acc->bankLogo) &bull; {{ $acc->bankLogo->name }} @endif
                                    </div>
                                </div>
                            </div>

                            <form method="POST" action="{{ route('accounts.destroy', $acc->id) }}" onsubmit="return confirm('Вы уверены, что хотите удалить или архивировать этот счёт?');">
                                @csrf
                                @method('DELETE')
                                <button type="submit" class="text-inkMuted hover:text-dangerRed p-1 transition" title="Удалить">
                                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" />
                                    </svg>
                                </button>
                            </form>
                        </div>

                        <div class="mt-4 pt-3 border-t border-borderSubtle flex items-baseline justify-between">
                            <span class="text-xs text-inkMuted">Баланс</span>
                            <span class="text-xl font-bold text-white">
                                {{ number_format($acc->current_balance, 2, '.', ' ') }} <span class="text-sm font-semibold text-emeraldBrand">{{ $acc->currency?->symbol }}</span>
                            </span>
                        </div>
                    </div>
                @empty
                    <div class="col-span-2 py-12 text-center text-inkMuted bg-card rounded-2xl border border-borderSubtle">
                        <svg class="w-10 h-10 mx-auto mb-3 text-inkMuted/40" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5" d="M3 10h18M7 15h1m4 0h1m-7 4h12a3 3 0 003-3V8a3 3 0 00-3-3H6a3 3 0 00-3 3v8a3 3 0 003 3z" />
                        </svg>
                        <p class="text-sm">Счетов пока нет. Создайте первый счёт справа.</p>
                    </div>
                @endforelse
            </div>
        </div>

        <!-- Right: Create Account Form -->
        <div class="lg:col-span-5 bg-card border border-borderSubtle rounded-2xl p-6 h-fit">
            <h2 class="text-base font-bold text-white tracking-tight mb-4 flex items-center gap-2">
                <svg class="w-5 h-5 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 6v6m0 0v6m0-6h6m-6 0H6" />
                </svg>
                <span>Новый счёт</span>
            </h2>

            <form method="POST" action="{{ route('accounts.store') }}" class="space-y-4">
                @csrf

                <!-- Account Name with Duplicate Warning -->
                <div>
                    <label class="block text-xs font-medium text-inkMuted mb-1.5">Название счёта</label>
                    <input type="text" name="name" x-model="name" required value="{{ old('name') }}"
                        class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition"
                        placeholder="Например: MBank, Kaspi Gold, Кошелек..."
                        autocomplete="off">

                    <!-- Live Duplicate Name Warning Box -->
                    <div x-show="isDuplicate" x-cloak class="mt-2.5 p-3 rounded-xl bg-canvas border border-amber-500/40 text-amber-300 text-xs flex flex-col gap-2">
                        <div class="flex items-start gap-2">
                            <svg class="w-4 h-4 flex-shrink-0 text-amber-400 mt-0.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z" />
                            </svg>
                            <span><strong>Внимание:</strong> Счёт с названием «<span x-text="name" class="font-bold underline text-white"></span>» уже есть в вашем списке!</span>
                        </div>
                        <label class="flex items-center gap-2 cursor-pointer text-white font-medium pl-6">
                            <input type="checkbox" name="allow_duplicate" value="1" x-model="allowDuplicate"
                                class="rounded bg-canvas border-borderSubtle text-emeraldBrand focus:ring-emeraldBrand">
                            <span>Разрешить создание дубликата с таким названием</span>
                        </label>
                    </div>

                    @error('name')
                        <p class="text-xs text-dangerRed mt-1">{{ $message }}</p>
                    @enderror
                </div>

                <!-- Bank Logo Selector -->
                <div>
                    <label class="block text-xs font-medium text-inkMuted mb-1.5">Логотип банка (необязательно)</label>
                    <select name="bank_logo_id"
                        class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm focus:outline-none focus:border-emeraldBrand transition">
                        <option value="">Без логотипа</option>
                        @foreach($bankLogos as $logo)
                            <option value="{{ $logo->id }}" {{ old('bank_logo_id') == $logo->id ? 'selected' : '' }}>
                                {{ $logo->name }}
                            </option>
                        @endforeach
                    </select>
                </div>

                <!-- Account Type -->
                <div>
                    <label class="block text-xs font-medium text-inkMuted mb-1.5">Тип счёта</label>
                    <select name="type" required
                        class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm focus:outline-none focus:border-emeraldBrand transition">
                        <option value="bank_card" {{ old('type') == 'bank_card' ? 'selected' : '' }}>Банковская карта</option>
                        <option value="cash" {{ old('type') == 'cash' ? 'selected' : '' }}>Наличные</option>
                        <option value="bank_account" {{ old('type') == 'bank_account' ? 'selected' : '' }}>Расчётный счёт</option>
                        <option value="deposit" {{ old('type') == 'deposit' ? 'selected' : '' }}>Депозит</option>
                        <option value="credit_card" {{ old('type') == 'credit_card' ? 'selected' : '' }}>Кредитная карта</option>
                        <option value="electronic_wallet" {{ old('type') == 'electronic_wallet' ? 'selected' : '' }}>Электронный кошелек</option>
                        <option value="investment" {{ old('type') == 'investment' ? 'selected' : '' }}>Инвестиционный счёт</option>
                    </select>
                </div>

                <!-- Currency & Initial Balance -->
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                        <label class="block text-xs font-medium text-inkMuted mb-1.5">Валюта</label>
                        <select name="currency_id" required
                            class="w-full px-3 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm focus:outline-none focus:border-emeraldBrand transition">
                            @foreach($currencies as $c)
                                <option value="{{ $c->id }}" {{ $c->code === 'KGS' ? 'selected' : '' }}>
                                    {{ $c->code }} ({{ $c->symbol }})
                                </option>
                            @endforeach
                        </select>
                    </div>

                    <div>
                        <label class="block text-xs font-medium text-inkMuted mb-1.5">Начальный остаток</label>
                        <input type="number" step="0.01" name="initial_balance" required value="{{ old('initial_balance', '0.00') }}"
                            class="w-full px-3 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm font-semibold focus:outline-none focus:border-emeraldBrand transition">
                    </div>
                </div>

                <!-- Color Picker -->
                <div>
                    <label class="block text-xs font-medium text-inkMuted mb-1.5">Цветовая метка</label>
                    <div class="flex items-center gap-3">
                        <input type="color" name="color" value="{{ old('color', '#00A389') }}"
                            class="w-9 h-9 rounded-xl cursor-pointer bg-canvas border border-borderSubtle p-0.5">
                        <span class="text-xs text-inkMuted">Цвет карточки</span>
                    </div>
                </div>

                <button type="submit"
                    class="w-full mt-3 py-3 px-4 bg-emeraldBrand hover:bg-emeraldHover text-white font-semibold rounded-xl transition flex items-center justify-center gap-2">
                    <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 6v6m0 0v6m0-6h6m-6 0H6" />
                    </svg>
                    <span>Создать счёт</span>
                </button>
            </form>
        </div>

    </div>

</div>
@endsection