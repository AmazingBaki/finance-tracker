@extends('layouts.app')

@section('title', 'Создать аккаунт')

@section('content')
<div class="max-w-md mx-auto my-12 bg-card border border-borderSubtle rounded-2xl p-8">
    <div class="text-center mb-8">
        <div class="w-12 h-12 rounded-2xl bg-surfaceElevated border border-borderSubtle mx-auto mb-4 flex items-center justify-center text-emeraldBrand">
            <svg class="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M18 9v3m0 0v3m0-3h3m-3 0h-3m-2-5a4 4 0 11-8 0 4 4 0 018 0zM3 20a6 6 0 0112 0v1H3v-1z" />
            </svg>
        </div>
        <h1 class="text-2xl font-bold text-white tracking-tight">Создать аккаунт</h1>
        <p class="text-xs text-inkMuted mt-1.5">Регистрация в сервисе Finance Tracker</p>
    </div>

    <form method="POST" action="{{ route('register.post') }}" class="space-y-4">
        @csrf

        <div>
            <label class="block text-xs font-medium text-inkMuted mb-1.5">Ваше имя</label>
            <input type="text" name="name" value="{{ old('name') }}" required autofocus
                class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition"
                placeholder="Иван Иванов">
            @error('name')
                <p class="text-xs text-dangerRed mt-1.5">{{ $message }}</p>
            @enderror
        </div>

        <div>
            <label class="block text-xs font-medium text-inkMuted mb-1.5">Email</label>
            <input type="email" name="email" value="{{ old('email') }}" required
                class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition"
                placeholder="user@example.com">
            @error('email')
                <p class="text-xs text-dangerRed mt-1.5">{{ $message }}</p>
            @enderror
        </div>

        <div>
            <label class="block text-xs font-medium text-inkMuted mb-1.5">Основная валюта</label>
            <select name="base_currency_id"
                class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm focus:outline-none focus:border-emeraldBrand transition">
                @foreach($currencies as $currency)
                    <option value="{{ $currency->id }}" {{ $currency->code === 'KGS' ? 'selected' : '' }}>
                        {{ $currency->code }} ({{ $currency->name }}) — {{ $currency->symbol }}
                    </option>
                @endforeach
            </select>
        </div>

        <div>
            <label class="block text-xs font-medium text-inkMuted mb-1.5">Пароль</label>
            <input type="password" name="password" required
                class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition"
                placeholder="Минимум 8 символов">
            @error('password')
                <p class="text-xs text-dangerRed mt-1.5">{{ $message }}</p>
            @enderror
        </div>

        <div>
            <label class="block text-xs font-medium text-inkMuted mb-1.5">Подтверждение пароля</label>
            <input type="password" name="password_confirmation" required
                class="w-full px-4 py-2.5 rounded-xl bg-canvas border border-borderSubtle text-white text-sm placeholder-inkMuted/50 focus:outline-none focus:border-emeraldBrand transition"
                placeholder="Повторите пароль">
        </div>

        <button type="submit"
            class="w-full mt-2 py-3 px-4 bg-emeraldBrand hover:bg-emeraldHover text-white font-semibold rounded-xl transition flex items-center justify-center gap-2">
            <span>Зарегистрироваться</span>
        </button>
    </form>

    <div class="mt-6 text-center text-xs text-inkMuted border-t border-borderSubtle pt-5">
        Уже есть аккаунт?
        <a href="{{ route('login') }}" class="text-emeraldBrand hover:underline font-semibold ml-1">Войти</a>
    </div>
</div>
@endsection
