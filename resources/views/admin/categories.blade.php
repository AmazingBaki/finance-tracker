@extends('layouts.app')

@section('title', 'Управление категориями')

@section('content')
<div class="space-y-6">

    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <div class="flex items-center gap-2 text-xs text-emeraldBrand font-semibold uppercase tracking-wider mb-1">
                <a href="{{ route('admin.index') }}" class="hover:underline flex items-center gap-1">
                    <span>&larr;</span>
                    <span>Панель администратора</span>
                </a>
            </div>
            <h1 class="text-xl font-bold text-white tracking-tight flex items-center gap-2.5">
                <svg class="w-6 h-6 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M7 7h.01M7 3h5c.512 0 1.024.195 1.414.586l7 7a2 2 0 010 2.828l-7 7a2 2 0 01-2.828 0l-7-7A1.994 1.994 0 013 12V7a4 4 0 014-4z" />
                </svg>
                <span>Категории и Банковские логотипы</span>
            </h1>
            <p class="text-xs text-inkMuted mt-1">Создание системных категорий и привязка логотипов банков</p>
        </div>
        <a href="{{ route('admin.bank-logos') }}" class="px-3.5 py-2 bg-surfaceElevated hover:bg-cardHover text-white rounded-xl text-xs font-semibold border border-borderSubtle transition flex items-center gap-2 self-start">
            <svg class="w-4 h-4 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 16l4.586-4.586a2 2 0 012.828 0L16 16m-2-2l1.586-1.586a2 2 0 012.828 0L20 14m-6-6h.01M6 20h12a2 2 0 002-2V6a2 2 0 00-2-2H6a2 2 0 00-2 2v12a2 2 0 002 2z" />
            </svg>
            <span>Логотипы банков ({{ $bankLogos->count() }})</span>
        </a>
    </div>

    <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">

        <!-- Left: Categories List with filter -->
        <div class="lg:col-span-7 bg-card border border-borderSubtle rounded-2xl p-6 space-y-4">
            <div class="flex items-center justify-between pb-3 border-b border-borderSubtle">
                <h2 class="text-sm font-semibold text-inkMuted uppercase tracking-wider">Список категорий</h2>
                <div class="flex items-center gap-1.5 bg-canvas p-1 rounded-xl border border-borderSubtle text-xs">
                    <a href="{{ route('admin.categories') }}" class="px-3 py-1 rounded-lg font-medium transition {{ !$type ? 'bg-surfaceElevated text-white' : 'text-inkMuted hover:text-white' }}">Все</a>
                    <a href="{{ route('admin.categories', ['type' => 'expense']) }}" class="px-3 py-1 rounded-lg font-medium transition {{ $type === 'expense' ? 'bg-dangerRed/15 text-dangerRed font-semibold' : 'text-inkMuted hover:text-white' }}">Расходы</a>
                    <a href="{{ route('admin.categories', ['type' => 'income']) }}" class="px-3 py-1 rounded-lg font-medium transition {{ $type === 'income' ? 'bg-emeraldBrand/15 text-emeraldBrand font-semibold' : 'text-inkMuted hover:text-white' }}">Доходы</a>
                </div>
            </div>

            <div class="divide-y divide-borderSubtle">
                @forelse($categories as $cat)
                    <div class="py-3 flex items-center justify-between gap-3 hover:bg-surfaceElevated/50 px-2 rounded-xl transition">
                        <div class="flex items-center gap-3">
                            @if($cat->bankLogo)
                                <div class="w-9 h-9 rounded-xl bg-canvas border border-borderSubtle p-1 flex items-center justify-center">
                                    <img src="{{ $cat->bankLogo->logo_url }}" alt="{{ $cat->bankLogo->name }}" class="max-w-full max-h-full object-contain">
                                </div>
                            @else
                                <div class="w-9 h-9 rounded-xl bg-surfaceElevated border border-borderSubtle flex items-center justify-center text-xs font-bold" style="color: {{ $cat->color ?? '#00A389' }}">
                                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M7 7h.01M7 3h5c.512 0 1.024.195 1.414.586l7 7a2 2 0 010 2.828l-7 7a2 2 0 01-2.828 0l-7-7A1.994 1.994 0 013 12V7a4 4 0 014-4z" />
                                    </svg>
                                </div>
                            @endif

                            <div>
                                <div class="text-sm font-semibold text-white flex items-center gap-2">
                                    <span>{{ $cat->name }}</span>
                                    @if($cat->is_system)
                                        <span class="text-[10px] px-1.5 py-0.5 bg-surfaceElevated text-emeraldBrand rounded border border-emeraldBrand/30 font-medium">Системная</span>
                                    @else
                                        <span class="text-[10px] px-1.5 py-0.5 bg-surfaceElevated text-inkMuted rounded">Пользовательская</span>
                                    @endif
                                    @if($cat->bankLogo)
                                        <span class="text-[10px] px-1.5 py-0.5 bg-surfaceElevated text-inkMuted rounded border border-borderSubtle">{{ $cat->bankLogo->name }}</span>
                                    @endif
                                </div>
                                <div class="text-xs text-inkMuted capitalize mt-0.5">
                                    {{ $cat->type === 'expense' ? 'Расход' : 'Доход' }}
                                    @if($cat->parent) &bull; Родитель: {{ $cat->parent->name }} @endif
                                </div>
                            </div>
                        </div>

                        <div class="flex items-center gap-2">
                            <form method="POST" action="{{ route('admin.categories.destroy', $cat->id) }}" onsubmit="return confirm('Удалить эту категорию?');">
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
                @empty
                    <div class="py-8 text-center text-inkMuted text-sm">Категорий не найдено</div>
                @endforelse
            </div>

            <div class="pt-3">
                {{ $categories->links() }}
            </div>
        </div>

        <!-- Right: Add System Category Form -->
        <div class="lg:col-span-5 bg-card border border-borderSubtle rounded-2xl p-6 h-fit">
            <h2 class="text-base font-bold text-white tracking-tight mb-4 flex items-center gap-2">
                <svg class="w-5 h-5 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 6v6m0 0v6m0-6h6m-6 0H6" />
                </svg>
                <span>Новая категория</span>
            </h2>

            <form method="POST" action="{{ route('admin.categories.store') }}" class="space-y-4">
                @csrf

                <div>
                    <label class="block text-xs font-medium text-inkMuted mb-1.5">Название категории</label>
                    <input type="text" name="name" required value="{{ old('name') }}"
                        class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition"
                        placeholder="Например: MBank переводы, Супермаркеты...">
                    @error('name')
                        <p class="text-xs text-dangerRed mt-1">{{ $message }}</p>
                    @enderror
                </div>

                <div>
                    <label class="block text-xs font-medium text-inkMuted mb-1.5">Тип операции</label>
                    <select name="type" required
                        class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm focus:outline-none focus:border-emeraldBrand transition">
                        <option value="expense" {{ old('type') === 'expense' ? 'selected' : '' }}>Расход</option>
                        <option value="income" {{ old('type') === 'income' ? 'selected' : '' }}>Доход</option>
                    </select>
                </div>

                <!-- Bank Logo Attachment -->
                <div>
                    <label class="block text-xs font-medium text-inkMuted mb-1.5">Логотип банка (необязательно)</label>
                    <select name="bank_logo_id"
                        class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm focus:outline-none focus:border-emeraldBrand transition">
                        <option value="">Без привязки к банку</option>
                        @foreach($bankLogos as $bl)
                            <option value="{{ $bl->id }}" {{ old('bank_logo_id') === $bl->id ? 'selected' : '' }}>
                                {{ $bl->name }}
                            </option>
                        @endforeach
                    </select>
                    <p class="text-[11px] text-inkMuted mt-1">Отобразит официальный логотип банка рядом с категорией</p>
                </div>

                <!-- Color -->
                <div>
                    <label class="block text-xs font-medium text-inkMuted mb-1.5">Цвет категории</label>
                    <div class="flex items-center gap-3">
                        <input type="color" name="color" value="{{ old('color', '#00A389') }}"
                            class="w-9 h-9 rounded-xl cursor-pointer bg-canvas border border-borderSubtle p-0.5">
                        <span class="text-xs text-inkMuted">Цветовая метка</span>
                    </div>
                </div>

                <button type="submit"
                    class="w-full mt-3 py-3 px-4 bg-emeraldBrand hover:bg-emeraldHover text-white font-semibold rounded-xl transition flex items-center justify-center gap-2">
                    <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 6v6m0 0v6m0-6h6m-6 0H6" />
                    </svg>
                    <span>Создать категорию</span>
                </button>
            </form>
        </div>

    </div>

</div>
@endsection