package com.govorun.lite.ui

import com.govorun.lite.BuildConfig

/**
 * Сборка без облака: адрес аккаунта не задан. Всё, что требует входа,
 * подписки или связи с сервисом вендора, в такой сборке не показываем.
 */
internal val offlineBuild: Boolean
    get() = BuildConfig.ACCOUNT_API_URL.isBlank()
