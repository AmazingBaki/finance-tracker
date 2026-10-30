@extends('layouts.app')

@section('title', 'Логотипы банков')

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
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 16l4.586-4.586a2 2 0 012.828 0L16 16m-2-2l1.586-1.586a2 2 0 012.828 0L20 14m-6-6h.01M6 20h12a2 2 0 002-2V6a2 2 0 00-2-2H6a2 2 0 00-2 2v12a2 2 0 002 2z" />
                </svg>
                <span>Банковские логотипы</span>
            </h1>
            <p class="text-xs text-inkMuted mt-1">Каталог логотипов банков для использования в счетах и категориях</p>
        </div>
        <a href="{{ route('admin.categories') }}" class="px-3.5 py-2 bg-surfaceElevated hover:bg-cardHover text-white rounded-xl text-xs font-semibold border border-borderSubtle transition flex items-center gap-2 self-start">
            <svg class="w-4 h-4 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M7 7h.01M7 3h5c.512 0 1.024.195 1.414.586l7 7a2 2 0 010 2.828l-7 7a2 2 0 01-2.828 0l-7-7A1.994 1.994 0 013 12V7a4 4 0 014-4z" />
            </svg>
            <span>Категории</span>
        </a>
    </div>

    <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">

        <!-- Left: Bank Logos Grid -->
        <div class="lg:col-span-7 bg-card border border-borderSubtle rounded-2xl p-6 space-y-4">
            <h2 class="text-sm font-semibold text-inkMuted uppercase tracking-wider pb-3 border-b border-borderSubtle">
                Загруженные банки ({{ $logos->count() }})
            </h2>

            <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                @forelse($logos as $logo)
                    <div class="p-3.5 rounded-xl bg-canvas border border-borderSubtle flex items-center justify-between gap-3 hover:border-emeraldBrand/50 transition">
                        <div class="flex items-center gap-3">
                            <div class="w-10 h-10 rounded-xl bg-card border border-borderSubtle p-1.5 flex items-center justify-center shrink-0">
                                @if($logo->logo_url)
                                    <img src="{{ $logo->logo_url }}" alt="{{ $logo->name }}" class="max-w-full max-h-full object-contain">
                                @else
                                    <svg class="w-5 h-5 text-inkMuted" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 21V5a2 2 0 00-2-2H7a2 2 0 00-2 2v16m14 0h2m-2 0h-5m-9 0H3m2 0h5M9 7h1m-1 4h1m4-4h1m-1 4h1m-5 10v-5a1 1 0 011-1h2a1 1 0 011 1v5m-4 0h4" />
                                    </svg>
                                @endif
                            </div>
                            <div>
                                <div class="font-bold text-white text-sm flex items-center gap-1.5">
                                    <span>{{ $logo->name }}</span>
                                    <span class="w-2 h-2 rounded-full" style="background-color: {{ $logo->color ?? '#00A389' }}"></span>
                                </div>
                                <div class="text-[11px] text-inkMuted mt-0.5">
                                    {{ $logo->accounts_count }} счетов &bull; {{ $logo->categories_count }} категорий
                                </div>
                            </div>
                        </div>

                        <form method="POST" action="{{ route('admin.bank-logos.destroy', $logo->id) }}" onsubmit="return confirm('Удалить логотип банка «{{ $logo->name }}»?');">
                            @csrf
                            @method('DELETE')
                            <button type="submit" class="text-inkMuted hover:text-dangerRed p-1 transition" title="Удалить">
                                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" />
                                </svg>
                            </button>
                        </form>
                    </div>
                @empty
                    <div class="col-span-2 py-8 text-center text-inkMuted text-sm">Банковские логотипы пока не добавлены</div>
                @endforelse
            </div>
        </div>

        <!-- Right: Upload New Bank Logo Form -->
        <div class="lg:col-span-5 bg-card border border-borderSubtle rounded-2xl p-6 h-fit">
            <h2 class="text-base font-bold text-white tracking-tight mb-4 flex items-center gap-2">
                <svg class="w-5 h-5 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 6v6m0 0v6m0-6h6m-6 0H6" />
                </svg>
                <span>Новый логотип банка</span>
            </h2>

            <form method="POST" action="{{ route('admin.bank-logos.store') }}" enctype="multipart/form-data" class="space-y-4">
                @csrf

                <div>
                    <label class="block text-xs font-medium text-inkMuted mb-1.5">Название банка</label>
                    <input type="text" name="name" required value="{{ old('name') }}"
                        class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition"
                        placeholder="Например: Demir Bank, Kaspi, MBank...">
                    @error('name')
                        <p class="text-xs text-dangerRed mt-1">{{ $message }}</p>
                    @enderror
                </div>

                <div>
                    <label class="block text-xs font-medium text-inkMuted mb-1.5">Код / идентификатор (slug)</label>
                    <input type="text" name="code" value="{{ old('code') }}"
                        class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition"
                        placeholder="например: demir, kaspi, mbank">
                    @error('code')
                        <p class="text-xs text-dangerRed mt-1">{{ $message }}</p>
                    @enderror
                </div>

                <!-- Brand Color -->
                <div>
                    <label class="block text-xs font-medium text-inkMuted mb-1.5">Фирменный цвет банка</label>
                    <div class="flex items-center gap-3">
                        <input type="color" name="color" value="{{ old('color', '#00A389') }}"
                            class="w-9 h-9 rounded-xl cursor-pointer bg-canvas border border-borderSubtle p-0.5">
                        <span class="text-xs text-inkMuted">Цвет оформления</span>
                    </div>
                </div>

                <!-- Upload File -->
                <div>
                    <label class="block text-xs font-medium text-inkMuted mb-1.5">Файл логотипа (SVG, PNG, WEBP)</label>
                    <input type="file" name="logo" accept="image/svg+xml,image/png,image/jpeg,image/webp"
                        class="w-full px-3 py-2 rounded-xl bg-canvas border border-borderSubtle text-inkMuted text-xs file:mr-3 file:py-1.5 file:px-3 file:rounded-lg file:border-0 file:text-xs file:font-semibold file:bg-surfaceElevated file:text-white hover:file:bg-cardHover cursor-pointer">
                    @error('logo')
                        <p class="text-xs text-dangerRed mt-1">{{ $message }}</p>
                    @enderror
                </div>

                <!-- Or Logo URL -->
                <div class="relative flex py-1 items-center">
                    <div class="flex-grow border-t border-borderSubtle"></div>
                    <span class="flex-shrink mx-3 text-inkMuted text-[10px] uppercase tracking-wider">или ссылка на картинку</span>
                    <div class="flex-grow border-t border-borderSubtle"></div>
                </div>

                <div>
                    <input type="url" name="logo_url" value="{{ old('logo_url') }}"
                        class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition text-sm"
                        placeholder="https://example.com/logo.svg">
                    @error('logo_url')
                        <p class="text-xs text-dangerRed mt-1">{{ $message }}</p>
                    @enderror
                </div>

                <button type="submit"
                    class="w-full mt-2 py-3 px-4 bg-emeraldBrand hover:bg-emeraldHover text-white font-semibold rounded-xl transition flex items-center justify-center gap-2">
                    <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 16l4.586-4.586a2 2 0 012.828 0L16 16m-2-2l1.586-1.586a2 2 0 012.828 0L20 14m-6-6h.01M6 20h12a2 2 0 002-2V6a2 2 0 00-2-2H6a2 2 0 00-2 2v12a2 2 0 002 2z" />
                    </svg>
                    <span>Сохранить логотип</span>
                </button>
            </form>
        </div>

    </div>

</div>
@endsection
