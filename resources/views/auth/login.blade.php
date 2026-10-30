@extends('layouts.app')

@section('title', 'Вход в систему')

@section('content')
<div class="max-w-md mx-auto my-12 bg-card border border-borderSubtle rounded-2xl p-8">
    <div class="text-center mb-8">
        <div class="w-12 h-12 rounded-2xl bg-surfaceElevated border border-borderSubtle mx-auto mb-4 flex items-center justify-center text-emeraldBrand">
            <svg class="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 15v2m-6 4h12a2 2 0 002-2v-6a2 2 0 00-2-2H6a2 2 0 00-2 2v6a2 2 0 002 2zm10-10V7a4 4 0 00-8 0v4h8z" />
            </svg>
        </div>
        <h1 class="text-2xl font-bold text-white tracking-tight">Вход в Finance Tracker</h1>
        <p class="text-xs text-inkMuted mt-1.5">Введите данные вашей учётной записи</p>
    </div>

    <form method="POST" action="{{ route('login.post') }}" class="space-y-4">
        @csrf

        <div>
            <label class="block text-xs font-medium text-inkMuted mb-1.5">Email</label>
            <input type="email" name="email" value="{{ old('email') }}" required autofocus
                class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition"
                placeholder="user@example.com">
            @error('email')
                <p class="text-xs text-dangerRed mt-1.5">{{ $message }}</p>
            @enderror
        </div>

        <div>
            <label class="block text-xs font-medium text-inkMuted mb-1.5">Пароль</label>
            <input type="password" name="password" required
                class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition"
                placeholder="••••••••">
            @error('password')
                <p class="text-xs text-dangerRed mt-1.5">{{ $message }}</p>
            @enderror
        </div>

        <div class="flex items-center justify-between text-xs pt-1">
            <label class="flex items-center gap-2 text-inkMuted cursor-pointer">
                <input type="checkbox" name="remember" class="rounded bg-canvas border-borderSubtle text-emeraldBrand focus:ring-emeraldBrand">
                <span>Запомнить меня</span>
            </label>
        </div>

        <button type="submit"
            class="w-full py-3 px-4 bg-emeraldBrand hover:bg-emeraldHover text-white font-semibold rounded-xl transition flex items-center justify-center gap-2 mt-2">
            <span>Войти</span>
        </button>
    </form>

    <div class="mt-6 text-center text-xs text-inkMuted border-t border-borderSubtle pt-5">
        Нет аккаунта?
        <a href="{{ route('register') }}" class="text-emeraldBrand hover:underline font-semibold ml-1">Зарегистрироваться</a>
    </div>
</div>
@endsection
