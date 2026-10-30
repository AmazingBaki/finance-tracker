@extends('layouts.app')

@section('title', 'Логотипы банков - Админка')

@section('content')
<div class="space-y-6">

    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <div class="flex items-center gap-2 text-xs text-indigo-400 font-semibold uppercase tracking-wider mb-1">
                <a href="{{ route('admin.index') }}" class="hover:underline">&larr; Панель администратора</a>
            </div>
            <h1 class="text-2xl font-bold text-white flex items-center gap-2">
                <span>🏦</span>
                <span>Банковские логотипы</span>
            </h1>
            <p class="text-sm text-slate-400 mt-1">Каталог логотипов банков для использования в счетах и категориях</p>
        </div>
        <a href="{{ route('admin.categories') }}" class="px-4 py-2 bg-indigo-600 hover:bg-indigo-500 text-white rounded-xl text-sm font-semibold transition flex items-center gap-1.5 self-start">
            <span>🏷️</span>
            <span>Перейти к категориям</span>
        </a>
    </div>

    <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">

        <!-- Left: Bank Logos Grid -->
        <div class="lg:col-span-7 bg-slate-800/80 border border-slate-700/60 rounded-2xl p-6 shadow-md space-y-4">
            <h2 class="text-base font-bold text-white pb-2 border-b border-slate-700/50">
                Загруженные банки ({{ $logos->count() }})
            </h2>

            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                @forelse($logos as $logo)
                    <div class="p-4 rounded-xl bg-slate-900/80 border border-slate-700/60 flex items-center justify-between gap-3 hover:border-slate-600 transition">
                        <div class="flex items-center gap-3">
                            <div class="w-12 h-12 rounded-xl bg-slate-800 border border-slate-700 p-2 flex items-center justify-center shrink-0">
                                @if($logo->logo_url)
                                    <img src="{{ $logo->logo_url }}" alt="{{ $logo->name }}" class="max-w-full max-h-full object-contain">
                                @else
                                    <span class="text-xl">🏦</span>
                                @endif
                            </div>
                            <div>
                                <div class="font-bold text-white text-sm flex items-center gap-1.5">
                                    <span>{{ $logo->name }}</span>
                                    <span class="w-2.5 h-2.5 rounded-full" style="background-color: {{ $logo->color ?? '#3B82F6' }}"></span>
                                </div>
                                <div class="text-xs text-slate-400 mt-0.5">
                                    Используется: {{ $logo->accounts_count }} счетов, {{ $logo->categories_count }} категорий
                                </div>
                            </div>
                        </div>

                        <form method="POST" action="{{ route('admin.bank-logos.destroy', $logo->id) }}" onsubmit="return confirm('Удалить логотип банка «{{ $logo->name }}»?');">
                            @csrf
                            @method('DELETE')
                            <button type="submit" class="text-slate-500 hover:text-rose-400 p-1.5 rounded-lg hover:bg-slate-800 transition" title="Удалить">
                                🗑️
                            </button>
                        </form>
                    </div>
                @empty
                    <div class="col-span-2 py-8 text-center text-slate-500 text-sm">Банковские логотипы пока не добавлены</div>
                @endforelse
            </div>
        </div>

        <!-- Right: Upload New Bank Logo Form -->
        <div class="lg:col-span-5 bg-slate-800/80 border border-slate-700/60 rounded-2xl p-6 shadow-md h-fit">
            <h2 class="text-lg font-bold text-white mb-4 flex items-center gap-2">
                <span>➕</span>
                <span>Добавить логотип банка</span>
            </h2>

            <form method="POST" action="{{ route('admin.bank-logos.store') }}" enctype="multipart/form-data" class="space-y-4">
                @csrf

                <div>
                    <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Название банка</label>
                    <input type="text" name="name" required value="{{ old('name') }}"
                        class="w-full px-4 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-indigo-500 transition"
                        placeholder="Например: Demir Bank, Kaspi, MBank...">
                    @error('name')
                        <p class="text-xs text-rose-400 mt-1">{{ $message }}</p>
                    @enderror
                </div>

                <div>
                    <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Код / идентификатор (slug)</label>
                    <input type="text" name="code" value="{{ old('code') }}"
                        class="w-full px-4 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-indigo-500 transition"
                        placeholder="например: demir, kaspi, mbank">
                    @error('code')
                        <p class="text-xs text-rose-400 mt-1">{{ $message }}</p>
                    @enderror
                </div>

                <!-- Brand Color -->
                <div>
                    <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Фирменный цвет банка</label>
                    <div class="flex items-center gap-3">
                        <input type="color" name="color" value="{{ old('color', '#3B82F6') }}"
                            class="w-10 h-10 rounded-xl cursor-pointer bg-slate-900 border border-slate-700 p-0.5">
                        <span class="text-xs text-slate-400">Цвет оформления карточки банка</span>
                    </div>
                </div>

                <!-- Upload File -->
                <div>
                    <label class="block text-xs font-semibold text-slate-400 uppercase tracking-wider mb-1">Загрузить файл логотипа (SVG, PNG, WEBP)</label>
                    <input type="file" name="logo" accept="image/svg+xml,image/png,image/jpeg,image/webp"
                        class="w-full px-3 py-2 rounded-xl bg-slate-900/90 border border-slate-700 text-slate-300 text-sm file:mr-3 file:py-1.5 file:px-3 file:rounded-lg file:border-0 file:text-xs file:font-semibold file:bg-indigo-600 file:text-white hover:file:bg-indigo-500 cursor-pointer">
                    @error('logo')
                        <p class="text-xs text-rose-400 mt-1">{{ $message }}</p>
                    @enderror
                </div>

                <!-- Or Logo URL -->
                <div class="relative flex py-1 items-center">
                    <div class="flex-grow border-t border-slate-700"></div>
                    <span class="flex-shrink mx-3 text-slate-500 text-xs uppercase">или ссылка на картинку</span>
                    <div class="flex-grow border-t border-slate-700"></div>
                </div>

                <div>
                    <input type="url" name="logo_url" value="{{ old('logo_url') }}"
                        class="w-full px-4 py-2.5 rounded-xl bg-slate-900/90 border border-slate-700 text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-indigo-500 transition text-sm"
                        placeholder="https://example.com/logo.svg">
                    @error('logo_url')
                        <p class="text-xs text-rose-400 mt-1">{{ $message }}</p>
                    @enderror
                </div>

                <button type="submit"
                    class="w-full mt-2 py-3 px-4 bg-indigo-600 hover:bg-indigo-500 text-white font-bold rounded-xl shadow-lg shadow-indigo-500/20 transition transform active:scale-[0.99] flex items-center justify-center gap-2">
                    <span>🏦 Сохранить логотип</span>
                </button>
            </form>
        </div>

    </div>

</div>
@endsection

