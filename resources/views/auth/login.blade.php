@extends('layouts.app')

@section('title', 'Вход в систему')

@section('content')
<div class="max-w-md mx-auto my-12 bg-slate-800/80 border border-slate-700/60 rounded-2xl p-8 shadow-xl">
    <div class="text-center mb-8">
        <div class="text-4xl mb-2">🔐</div>
        <h1 class="text-2xl font-bold text-white">Вход в Finance Tracker</h1>
        <p class="text-sm text-slate-400 mt-1">Управляйте своими расходами и доходами</p>
    </div>

    <form method="POST" action="{{ route('login.post') }}" class="space-y-5">
        @csrf

        <div>
            <label class="block text-sm font-medium text-slate-300 mb-1">Email</label>
            <input type="email" name="email" value="{{ old('email') }}" required autofocus
                class="w-full px-4 py-2.5 rounded-xl bg-slate-900/80 border border-slate-700 text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-emerald-500 focus:border-transparent transition"
                placeholder="user@example.com">
            @error('email')
                <p class="text-xs text-rose-400 mt-1.5">{{ $message }}</p>
            @enderror
        </div>

        <div>
            <label class="block text-sm font-medium text-slate-300 mb-1">Пароль</label>
            <input type="password" name="password" required
                class="w-full px-4 py-2.5 rounded-xl bg-slate-900/80 border border-slate-700 text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-emerald-500 focus:border-transparent transition"
                placeholder="••••••••">
            @error('password')
                <p class="text-xs text-rose-400 mt-1.5">{{ $message }}</p>
            @enderror
        </div>

        <div class="flex items-center justify-between text-sm">
            <label class="flex items-center gap-2 text-slate-400 cursor-pointer">
                <input type="checkbox" name="remember" class="rounded bg-slate-900 border-slate-700 text-emerald-500 focus:ring-emerald-500">
                <span>Запомнить меня</span>
            </label>
        </div>

        <button type="submit"
            class="w-full py-3 px-4 bg-emerald-500 hover:bg-emerald-400 text-slate-950 font-bold rounded-xl shadow-lg shadow-emerald-500/20 transition transform active:scale-[0.99]">
            Войти
        </button>
    </form>

    <div class="mt-6 text-center text-sm text-slate-400">
        Нет аккаунта?
        <a href="{{ route('register') }}" class="text-emerald-400 hover:text-emerald-300 font-medium ml-1">Зарегистрироваться</a>
    </div>
</div>
@endsection

