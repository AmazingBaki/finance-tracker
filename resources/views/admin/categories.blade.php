@extends('layouts.app')

@section('title', 'Управление категориями - Админка')

@section('content')
<div class="space-y-6">

    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <div class="flex items-center gap-2 text-xs text-indigo-400 font-semibold uppercase tracking-wider mb-1">
                <a href="{{ route('admin.index') }}" class="hover:underline">&larr; Панель администратора</a>
            </div>
            <h1 class="text-2xl font-bold text-white flex items-center gap-2">
                <span>🏷️</span>
                <span>Категории и Банковские логотипы</span>
            </h1>
            <p class="text-sm text-slate-400 mt-1">Добавляйте общесистемные категории и привязывайте к ним логотипы банков</p>
        </div>
        <a href="{{ route('admin.bank-logos') }}" class="px-4 py-2 bg-slate-700 hover:bg-slate-600 text-white rounded-xl text-sm font-semibold transition flex items-center gap-1.5 self-start">
            <span>🏦</span>
            <span>Логотипы банков ({{ $bankLogos->count() }})</span>
        </a>
    </div>

    <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">

        <!-- Left: Categories List with filter -->
        <div class="lg:col-span-7 bg-slate-800/80 border border-slate-700/60 rounded-2xl p-6 shadow-md space-y-4">
            <div class="flex items-center justify-between pb-2 border-b border-slate-700/50">
                <h2 class="text-base font-bold text-white">Список категорий</h2>
                <div class="flex items-center gap-1 bg-slate-900 p-1 rounded-lg border border-slate-700 text-xs">
                    <a href="{{ route('admin.categories') }}" class="px-2.5 py-1 rounded {{ !$type ? 'bg-indigo-600 text-white font-semibold' : 'text-slate-400 hover:text-white' }}">Все</a>
                    <a href="{{ route('admin.categories', ['type' => 'expense']) }}" class="px-2.5 py-1 rounded {{ $type === 'expense' ? 'bg-rose-600 text-white font-semibold' : 'text-slate-400 hover:text-white' }}">Расходы</a>
                    <a href="{{ route('admin.categories', ['type' => 'income']) }}" class="px-2.5 py-1 rounded {{ $type === 'income' ? 'bg-emerald-600 text-white font-semibold' : 'text-slate-400 hover:text-white' }}">Доходы</a>
                </div>
            </div>

            <div class="divide-y divide-slate-700/40">
                @forelse($categories as $cat)
                    <div class="py-3 flex items-center justify-between gap-3 hover:bg-slate-700/20 px-2 rounded-lg transition">
                        <div class="flex items-center gap-3">
                            @if($cat->bankLogo)
                                <div class="w-9 h-9 rounded-xl bg-slate-900 border border-slate-700 p-1 flex items-center justify-center">
                                    <img src="{{ $cat->bankLogo->logo_url }}" alt="{{ $cat->bankLogo->name }}" class="max-w-full max-h-full object-contain">
                                </div>
                            @else
                                <div class="w-9 h-9 rounded-xl flex items-center justify-center text-sm font-bold" style="background-color: {{ $cat->color ?? '#3B82F6' }}22; color: {{ $cat->color ?? '#3B82F6' }}">
                                    🏷️
                                </div>
                            @endif

                            <div>
                                <div class="text-sm font-semibold text-white flex items-center gap-2">
                                    <span>{{ $cat->name }}</span>
                                    @if($cat->is_system)
                                        <span class="text-[10px] px-1.5 py-0.2 bg-indigo-500/20 text-indigo-300 border border-indigo-500/30 rounded font-semibold">Системная</span>
                                    @else
                                        <span class="text-[10px] px-1.5 py-0.2 bg-slate-700 text-slate-400 rounded">Пользовательская</span>
                                    @endif
                                    @if($cat->bankLogo)
                                        <span class="text-[10px] px-1.5 py-0.2 bg-emerald-500/15 text-emerald-300 border border-emerald-500/25 rounded">Банк: {{ $cat->bankLogo->name }}</span>
                                    @endif
                                </div>
                                <div class="text-xs text-slate-400 capitalize mt-0.5">
                                    {{ $cat->type === 'expense' ? 'Расход' : 'Доход' }}
                                    @if($cat->parent) &bull; Родитель: {{ $cat->parent->name }} @endif
                                </div>
                            </div>
                        </div>

                        <div class="flex items-center gap-2">
                            <form method="POST" action="{{ route('admin.categories.destroy', $cat->id) }}" onsubmit="return confirm('Удалить эту категорию?');">
                                @csrf
                                @method('DELETE')
                                <button type="submit" class="text-slate-500 hover:text-rose-400 p-1 text-sm transition" title="Удалить">
                                    🗑️
                                </button>
                            </form>
                        </div>
                    </div>
                @empty
                    <div class="py-8 text-center text-slate-500 text-sm">Категорий не найдено</div>
                @endforelse
            </div>

            <div class="pt-3">
                {{ $categories->links() }}
            </div>
        </div>

        <!-- Right: Add System Category Form -->
        <div class="lg:col-span-5 bg-slate-800/80 border border-slate-700/60 rounded-2xl p-6 shadow-md h-fit">
            <h2 class="text-lg font-bold text-white mb-4 flex items-center gap-2">
                <span>➕</span>
                <span>Добавить категорию</span>
            </h2>

            <form method="POST" action="{{ route('admin.categories.store') }}" class="space-y-4">
                @csrf

                <div>
                    <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Название категории</label>
                    <input type="text" name="name" required value="{{ old('name') }}"
                        class="w-full px-4 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-indigo-500 transition"
                        placeholder="Например: MBank переводы, Супермаркеты...">
                    @error('name')
                        <p class="text-xs text-rose-400 mt-1">{{ $message }}</p>
                    @enderror
                </div>

                <div>
                    <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Тип операции</label>
                    <select name="type" required
                        class="w-full px-4 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white focus:outline-none focus:ring-2 focus:ring-indigo-500 transition">
                        <option value="expense" {{ old('type') === 'expense' ? 'selected' : '' }}>🔴 Расход</option>
                        <option value="income" {{ old('type') === 'income' ? 'selected' : '' }}>🟢 Доход</option>
                    </select>
                </div>

                <!-- Bank Logo Attachment -->
                <div>
                    <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Банковский логотип (для банковских категорий)</label>
                    <select name="bank_logo_id"
                        class="w-full px-4 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white focus:outline-none focus:ring-2 focus:ring-indigo-500 transition">
                        <option value="">Без привязки к банку</option>
                        @foreach($bankLogos as $bl)
                            <option value="{{ $bl->id }}" {{ old('bank_logo_id') === $bl->id ? 'selected' : '' }}>
                                🏦 {{ $bl->name }}
                            </option>
                        @endforeach
                    </select>
                    <p class="text-xs text-slate-500 mt-1">Привязка логотипа отобразит значок банка рядом с этой категорией</p>
                </div>

                <!-- Color -->
                <div>
                    <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Цвет категории</label>
                    <div class="flex items-center gap-3">
                        <input type="color" name="color" value="{{ old('color', '#6366F1') }}"
                            class="w-10 h-10 rounded-xl cursor-pointer bg-slate-900 border border-slate-700 p-0.5">
                        <span class="text-xs text-slate-400">Цветовая метка в отчетах</span>
                    </div>
                </div>

                <button type="submit"
                    class="w-full mt-3 py-3 px-4 bg-indigo-600 hover:bg-indigo-500 text-white font-bold rounded-xl shadow-lg shadow-indigo-500/20 transition transform active:scale-[0.99] flex items-center justify-center gap-2">
                    <span>➕ Создать категорию</span>
                </button>
            </form>
        </div>

    </div>

</div>
@endsection

