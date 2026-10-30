@extends('layouts.app')

@section('title', 'Панель администратора')

@section('content')
<div class="space-y-6">

    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-xl font-bold text-white tracking-tight flex items-center gap-2.5">
                <svg class="w-6 h-6 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 12l2 2 4-4m5.618-4.016A11.955 11.955 0 0112 2.944a11.955 11.955 0 01-8.618 3.04A12.02 12.02 0 003 9c0 5.591 3.824 10.29 9 11.622 5.176-1.332 9-6.03 9-11.622 0-1.042-.133-2.052-.382-3.016z" />
                </svg>
                <span>Панель управления администратора</span>
            </h1>
            <p class="text-xs text-inkMuted mt-1">Системные категории, банковские логотипы и права пользователей</p>
        </div>

        <div class="flex items-center gap-2.5">
            <a href="{{ route('admin.categories') }}" class="px-3.5 py-2 bg-surfaceElevated hover:bg-cardHover text-white rounded-xl text-xs font-semibold border border-borderSubtle transition flex items-center gap-2">
                <svg class="w-4 h-4 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M7 7h.01M7 3h5c.512 0 1.024.195 1.414.586l7 7a2 2 0 010 2.828l-7 7a2 2 0 01-2.828 0l-7-7A1.994 1.994 0 013 12V7a4 4 0 014-4z" />
                </svg>
                <span>Категории и Банки</span>
            </a>
            <a href="{{ route('admin.bank-logos') }}" class="px-3.5 py-2 bg-surfaceElevated hover:bg-cardHover text-white rounded-xl text-xs font-semibold border border-borderSubtle transition flex items-center gap-2">
                <svg class="w-4 h-4 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 16l4.586-4.586a2 2 0 012.828 0L16 16m-2-2l1.586-1.586a2 2 0 012.828 0L20 14m-6-6h.01M6 20h12a2 2 0 002-2V6a2 2 0 00-2-2H6a2 2 0 00-2 2v12a2 2 0 002 2z" />
                </svg>
                <span>Логотипы банков</span>
            </a>
        </div>
    </div>

    <!-- Stats Grid -->
    <div class="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-3">
        <div class="bg-card border border-borderSubtle rounded-2xl p-4 text-center">
            <div class="text-[11px] font-medium text-inkMuted uppercase">Пользователей</div>
            <div class="text-2xl font-bold text-white mt-1">{{ $stats['users_count'] }}</div>
        </div>
        <div class="bg-card border border-borderSubtle rounded-2xl p-4 text-center">
            <div class="text-[11px] font-medium text-inkMuted uppercase">Админов</div>
            <div class="text-2xl font-bold text-emeraldBrand mt-1">{{ $stats['admins_count'] }}</div>
        </div>
        <div class="bg-card border border-borderSubtle rounded-2xl p-4 text-center">
            <div class="text-[11px] font-medium text-inkMuted uppercase">Транзакций</div>
            <div class="text-2xl font-bold text-white mt-1">{{ $stats['transactions_count'] }}</div>
        </div>
        <div class="bg-card border border-borderSubtle rounded-2xl p-4 text-center">
            <div class="text-[11px] font-medium text-inkMuted uppercase">Счетов</div>
            <div class="text-2xl font-bold text-white mt-1">{{ $stats['accounts_count'] }}</div>
        </div>
        <div class="bg-card border border-borderSubtle rounded-2xl p-4 text-center">
            <div class="text-[11px] font-medium text-inkMuted uppercase">Категорий</div>
            <div class="text-2xl font-bold text-white mt-1">{{ $stats['categories_count'] }}</div>
        </div>
        <div class="bg-card border border-borderSubtle rounded-2xl p-4 text-center">
            <div class="text-[11px] font-medium text-inkMuted uppercase">Логотипов</div>
            <div class="text-2xl font-bold text-white mt-1">{{ $stats['bank_logos_count'] }}</div>
        </div>
    </div>

    <!-- Quick Sections Overview -->
    <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
        <!-- Categories Card -->
        <a href="{{ route('admin.categories') }}" class="group bg-card hover:bg-cardHover border border-borderSubtle hover:border-emeraldBrand/50 rounded-2xl p-6 transition block">
            <div class="flex items-center justify-between mb-3">
                <div class="w-10 h-10 rounded-xl bg-surfaceElevated border border-borderSubtle flex items-center justify-center text-emeraldBrand">
                    <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M7 7h.01M7 3h5c.512 0 1.024.195 1.414.586l7 7a2 2 0 010 2.828l-7 7a2 2 0 01-2.828 0l-7-7A1.994 1.994 0 013 12V7a4 4 0 014-4z" />
                    </svg>
                </div>
                <span class="text-emeraldBrand text-xs font-semibold group-hover:translate-x-1 transition">&rarr;</span>
            </div>
            <h3 class="text-base font-bold text-white group-hover:text-emeraldBrand transition">Управление категориями</h3>
            <p class="text-xs text-inkMuted mt-1">Добавление общесистемных категорий доходов и расходов, привязка банковских логотипов и цветов.</p>
        </a>

        <!-- Bank Logos Card -->
        <a href="{{ route('admin.bank-logos') }}" class="group bg-card hover:bg-cardHover border border-borderSubtle hover:border-emeraldBrand/50 rounded-2xl p-6 transition block">
            <div class="flex items-center justify-between mb-3">
                <div class="w-10 h-10 rounded-xl bg-surfaceElevated border border-borderSubtle flex items-center justify-center text-emeraldBrand">
                    <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 16l4.586-4.586a2 2 0 012.828 0L16 16m-2-2l1.586-1.586a2 2 0 012.828 0L20 14m-6-6h.01M6 20h12a2 2 0 002-2V6a2 2 0 00-2-2H6a2 2 0 00-2 2v12a2 2 0 002 2z" />
                    </svg>
                </div>
                <span class="text-emeraldBrand text-xs font-semibold group-hover:translate-x-1 transition">&rarr;</span>
            </div>
            <h3 class="text-base font-bold text-white group-hover:text-emeraldBrand transition">Каталог логотипов банков</h3>
            <p class="text-xs text-inkMuted mt-1">Загрузка SVG/PNG логотипов банков (MBank, Optima, Demir, Kaspi и др.) для выбора в категориях и счетах.</p>
        </a>
    </div>

    <!-- Users Management Table -->
    <div class="bg-card border border-borderSubtle rounded-2xl p-6">
        <h2 class="text-base font-bold text-white tracking-tight mb-4 flex items-center gap-2">
            <svg class="w-5 h-5 text-emeraldBrand" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4.354a4 4 0 110 5.292M15 21H3v-1a6 6 0 0112 0v1zm0 0h6v-1a6 6 0 00-9-5.197M13 7a4 4 0 11-8 0 4 4 0 018 0z" />
            </svg>
            <span>Список пользователей</span>
        </h2>

        <div class="overflow-x-auto">
            <table class="w-full text-left text-sm text-inkMuted">
                <thead class="text-xs uppercase bg-canvas text-inkMuted border-b border-borderSubtle">
                    <tr>
                        <th class="py-3 px-4">Имя</th>
                        <th class="py-3 px-4">Email</th>
                        <th class="py-3 px-4">Роль</th>
                        <th class="py-3 px-4">Регистрация</th>
                        <th class="py-3 px-4 text-right">Действие</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-borderSubtle">
                    @foreach($recentUsers as $u)
                        <tr class="hover:bg-surfaceElevated/50">
                            <td class="py-3 px-4 font-medium text-white">{{ $u->name }}</td>
                            <td class="py-3 px-4 text-inkMuted">{{ $u->email }}</td>
                            <td class="py-3 px-4">
                                @if($u->is_admin)
                                    <span class="px-2 py-0.5 text-xs bg-emeraldBrand/15 text-emeraldBrand border border-emeraldBrand/30 rounded font-semibold">Администратор</span>
                                @else
                                    <span class="px-2 py-0.5 text-xs bg-surfaceElevated text-inkMuted rounded">Пользователь</span>
                                @endif
                            </td>
                            <td class="py-3 px-4 text-xs text-inkMuted">{{ $u->created_at->translatedFormat('d M Y') }}</td>
                            <td class="py-3 px-4 text-right">
                                @if($u->id !== auth()->id())
                                    <form method="POST" action="{{ route('admin.users.toggle-admin', $u->id) }}" class="inline">
                                        @csrf
                                        <button type="submit" class="text-xs px-2.5 py-1 rounded-lg border transition {{ $u->is_admin ? 'border-amber-500/30 text-amber-300 hover:bg-amber-500/10' : 'border-borderSubtle text-white hover:bg-surfaceElevated' }}">
                                            {{ $u->is_admin ? 'Снять админа' : 'Сделать админом' }}
                                        </button>
                                    </form>
                                @else
                                    <span class="text-xs text-inkMuted italic">Вы</span>
                                @endif
                            </td>
                        </tr>
                    @endforeach
                </tbody>
            </table>
        </div>
    </div>

</div>
@endsection
