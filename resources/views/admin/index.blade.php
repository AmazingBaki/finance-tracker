@extends('layouts.app')

@section('title', 'Панель администратора')

@section('content')
<div class="space-y-6">

    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-2xl font-bold text-white flex items-center gap-2">
                <span>🛡️</span>
                <span>Панель управления администратора</span>
            </h1>
            <p class="text-sm text-slate-400 mt-1">Управление системными категориями, банковскими логотипами и пользователями</p>
        </div>

        <div class="flex items-center gap-3">
            <a href="{{ route('admin.categories') }}" class="px-4 py-2 bg-indigo-600 hover:bg-indigo-500 text-white rounded-xl text-sm font-semibold shadow transition flex items-center gap-1.5">
                <span>🏷️</span>
                <span>Категории и Банки</span>
            </a>
            <a href="{{ route('admin.bank-logos') }}" class="px-4 py-2 bg-slate-700 hover:bg-slate-600 text-white rounded-xl text-sm font-semibold shadow transition flex items-center gap-1.5">
                <span>🏦</span>
                <span>Логотипы банков</span>
            </a>
        </div>
    </div>

    <!-- Stats Grid -->
    <div class="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-4">
        <div class="bg-slate-800/80 border border-slate-700/60 rounded-2xl p-4 text-center">
            <div class="text-xs font-semibold text-slate-400 uppercase">Пользователей</div>
            <div class="text-2xl font-extrabold text-white mt-1">{{ $stats['users_count'] }}</div>
        </div>
        <div class="bg-slate-800/80 border border-slate-700/60 rounded-2xl p-4 text-center">
            <div class="text-xs font-semibold text-slate-400 uppercase">Админов</div>
            <div class="text-2xl font-extrabold text-indigo-400 mt-1">{{ $stats['admins_count'] }}</div>
        </div>
        <div class="bg-slate-800/80 border border-slate-700/60 rounded-2xl p-4 text-center">
            <div class="text-xs font-semibold text-slate-400 uppercase">Транзакций</div>
            <div class="text-2xl font-extrabold text-emerald-400 mt-1">{{ $stats['transactions_count'] }}</div>
        </div>
        <div class="bg-slate-800/80 border border-slate-700/60 rounded-2xl p-4 text-center">
            <div class="text-xs font-semibold text-slate-400 uppercase">Счетов</div>
            <div class="text-2xl font-extrabold text-blue-400 mt-1">{{ $stats['accounts_count'] }}</div>
        </div>
        <div class="bg-slate-800/80 border border-slate-700/60 rounded-2xl p-4 text-center">
            <div class="text-xs font-semibold text-slate-400 uppercase">Категорий</div>
            <div class="text-2xl font-extrabold text-amber-400 mt-1">{{ $stats['categories_count'] }}</div>
        </div>
        <div class="bg-slate-800/80 border border-slate-700/60 rounded-2xl p-4 text-center">
            <div class="text-xs font-semibold text-slate-400 uppercase">Логотипов банков</div>
            <div class="text-2xl font-extrabold text-purple-400 mt-1">{{ $stats['bank_logos_count'] }}</div>
        </div>
    </div>

    <!-- Quick Sections Overview -->
    <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
        <!-- Categories Card -->
        <a href="{{ route('admin.categories') }}" class="group bg-slate-800/80 hover:bg-slate-800 border border-slate-700/60 hover:border-indigo-500/50 rounded-2xl p-6 transition shadow-sm block">
            <div class="flex items-center justify-between mb-3">
                <span class="text-3xl">🏷️</span>
                <span class="text-indigo-400 text-sm font-semibold group-hover:translate-x-1 transition">&rarr;</span>
            </div>
            <h3 class="text-lg font-bold text-white group-hover:text-indigo-300 transition">Управление категориями</h3>
            <p class="text-sm text-slate-400 mt-1">Добавление общесистемных категорий доходов и расходов, назначение банковских логотипов и цветов.</p>
        </a>

        <!-- Bank Logos Card -->
        <a href="{{ route('admin.bank-logos') }}" class="group bg-slate-800/80 hover:bg-slate-800 border border-slate-700/60 hover:border-purple-500/50 rounded-2xl p-6 transition shadow-sm block">
            <div class="flex items-center justify-between mb-3">
                <span class="text-3xl">🏦</span>
                <span class="text-purple-400 text-sm font-semibold group-hover:translate-x-1 transition">&rarr;</span>
            </div>
            <h3 class="text-lg font-bold text-white group-hover:text-purple-300 transition">Загрузка логотипов банков</h3>
            <p class="text-sm text-slate-400 mt-1">Загружайте SVG/PNG логотипы банков (MBank, Optima, Demir, Kaspi и др.) для выбора в категориях и счетах.</p>
        </a>
    </div>

    <!-- Users Management Table -->
    <div class="bg-slate-800/80 border border-slate-700/60 rounded-2xl p-6 shadow-md">
        <h2 class="text-lg font-bold text-white mb-4 flex items-center gap-2">
            <span>👥</span>
            <span>Список пользователей</span>
        </h2>

        <div class="overflow-x-auto">
            <table class="w-full text-left text-sm text-slate-300">
                <thead class="text-xs uppercase bg-slate-900/60 text-slate-400 border-b border-slate-700">
                    <tr>
                        <th class="py-3 px-4">Имя</th>
                        <th class="py-3 px-4">Email</th>
                        <th class="py-3 px-4">Роль</th>
                        <th class="py-3 px-4">Регистрация</th>
                        <th class="py-3 px-4 text-right">Действие</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-700/40">
                    @foreach($recentUsers as $u)
                        <tr class="hover:bg-slate-700/20">
                            <td class="py-3 px-4 font-medium text-white">{{ $u->name }}</td>
                            <td class="py-3 px-4 text-slate-300">{{ $u->email }}</td>
                            <td class="py-3 px-4">
                                @if($u->is_admin)
                                    <span class="px-2 py-0.5 text-xs bg-indigo-500/20 text-indigo-300 border border-indigo-500/30 rounded-full font-semibold">Администратор</span>
                                @else
                                    <span class="px-2 py-0.5 text-xs bg-slate-700 text-slate-400 rounded-full">Пользователь</span>
                                @endif
                            </td>
                            <td class="py-3 px-4 text-xs text-slate-400">{{ $u->created_at->translatedFormat('d M Y') }}</td>
                            <td class="py-3 px-4 text-right">
                                @if($u->id !== auth()->id())
                                    <form method="POST" action="{{ route('admin.users.toggle-admin', $u->id) }}" class="inline">
                                        @csrf
                                        <button type="submit" class="text-xs px-2.5 py-1 rounded-lg border transition {{ $u->is_admin ? 'border-amber-500/30 text-amber-300 hover:bg-amber-500/10' : 'border-indigo-500/30 text-indigo-300 hover:bg-indigo-500/10' }}">
                                            {{ $u->is_admin ? 'Снять админа' : 'Сделать админом' }}
                                        </button>
                                    </form>
                                @else
                                    <span class="text-xs text-slate-500 italic">Вы</span>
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

