@extends('layouts.app')

@section('title', 'Регистрация')

@section('content')
<div class="max-w-md mx-auto my-12 bg-slate-800/80 border border-slate-700/60 rounded-2xl p-8 shadow-xl">
    <div class="text-center mb-8">
        <div class="text-4xl mb-2">✨</div>
        <h1 class="text-2xl font-bold text-white">Создать аккаунт</h1>
        <p class="text-sm text-slate-400 mt-1">Начните вести личный бюджет легко и наглядно</p>
    </div>

    <form method="POST" action="{{ route('register.post') }}" class="space-y-4">
        @csrf

        <div>
            <label class="block text-sm font-medium text-slate-300 mb-1">Ваше имя</label>
            <input type="text" name="name" value="{{ old('name') }}" required autofocus
                class="w-full px-4 py-2.5 rounded-xl bg-slate-900/80 border border-slate-700 text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-emerald-500 transition"
                placeholder="Иван Иванов">
            @error('name')
                <p class="text-xs text-rose-400 mt-1.5">{{ $message }}</p>
            @enderror
        </div>

        <div>
            <label class="block text-sm font-medium text-slate-300 mb-1">Email</label>
            <input type="email" name="email" value="{{ old('email') }}" required
                class="w-full px-4 py-2.5 rounded-xl bg-slate-900/80 border border-slate-700 text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-emerald-500 transition"
                placeholder="user@example.com">
            @error('email')
                <p class="text-xs text-rose-400 mt-1.5">{{ $message }}</p>
            @enderror
        </div>

        <div>
            <label class="block text-sm font-medium text-slate-300 mb-1">Основная валюта</label>
            <select name="base_currency_id"
                class="w-full px-4 py-2.5 rounded-xl bg-slate-900/80 border border-slate-700 text-white focus:outline-none focus:ring-2 focus:ring-emerald-500 transition">
                @foreach($currencies as $currency)
                    <option value="{{ $currency->id }}" {{ $currency->code === 'KGS' ? 'selected' : '' }}>
                        {{ $currency->code }} ({{ $currency->name }}) - {{ $currency->symbol }}
                    </option>
                @endforeach
            </select>
        </div>

        <div>
            <label class="block text-sm font-medium text-slate-300 mb-1">Пароль</label>
            <input type="password" name="password" required
                class="w-full px-4 py-2.5 rounded-xl bg-slate-900/80 border border-slate-700 text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-emerald-500 transition"
                placeholder="Минимум 8 символов">
            @error('password')
                <p class="text-xs text-rose-400 mt-1.5">{{ $message }}</p>
            @enderror
        </div>

        <div>
            <label class="block text-sm font-medium text-slate-300 mb-1">Подтверждение пароля</label>
            <input type="password" name="password_confirmation" required
                class="w-full px-4 py-2.5 rounded-xl bg-slate-900/80 border border-slate-700 text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-emerald-500 transition"
                placeholder="Повторите пароль">
        </div>

        <button type="submit"
            class="w-full mt-2 py-3 px-4 bg-emerald-500 hover:bg-emerald-400 text-slate-950 font-bold rounded-xl shadow-lg shadow-emerald-500/20 transition transform active:scale-[0.99]">
            Зарегистрироваться
        </button>
    </form>

    <div class="mt-6 text-center text-sm text-slate-400">
        Уже есть аккаунт?
        <a href="{{ route('login') }}" class="text-emerald-400 hover:text-emerald-300 font-medium ml-1">Войти</a>
    </div>
</div>
@endsection

