# -*- coding: utf-8 -*-
"""Проверка ИИН: действующий ли это сотрудник фонда (контроль доступа к данным по человеку).

Спрашиваем SSO (`POST {sso_server}/iin`, GO-SSO handlers/api/iin.go), а не AD
напрямую: правило «кто сотрудник» живёт в одном месте. SSO ищет ИИН в атрибуте
`telephoneNumber` и не считает сотрудниками отключённые учётки и учётки в OU
уволенных и служебных (LDAP_IGNORE_OU в .env GO-SSO).

Сотрудник с пустым `telephoneNumber` в AD сотрудником не распознаётся - это
закрывается заполнением ИИН в AD, а не здесь (15.12.2026: 18 таких учёток,
список передан безопасникам).

`iin_in_ad(iin)` -> True, если есть действующий сотрудник с этим ИИН.
  - ИИН не 12 цифр или SSO отверг его (не сходится контрольная цифра) -> `ValueError`;
  - SSO не ответил, ответил ошибкой или без поля `employee` -> `AdUnavailable`:
    решение о доступе по неполным данным не принимается (вызывающий отказывает).
"""
import re

import requests

from app_config import sso_server
from util.logger import log

CONNECT_TIMEOUT = 5
READ_TIMEOUT = 15

# одна сессия на процесс: поиск по ФИО проверяет до 100 ИИН подряд, соединение переиспользуется
_session = requests.Session()


class AdUnavailable(Exception):
    """SSO (или AD за ним) не ответил или ответил ошибкой."""


def iin_in_ad(iin: str) -> bool:
    iin = str(iin or '').strip()
    if not re.fullmatch(r'\d{12}', iin):
        raise ValueError('Неверно указан ИИН!')
    try:
        resp = _session.post(f'{sso_server}/iin', json={'iin': iin},
                             timeout=(CONNECT_TIMEOUT, READ_TIMEOUT))
    except requests.RequestException as e:
        log.exception('IIN CHECK. Ошибка запроса к SSO')
        raise AdUnavailable(str(e)) from e

    try:
        data = resp.json()
    except ValueError:
        data = {}

    if resp.status_code == 400:
        # ИИН с ошибкой (контрольная цифра): SSO его не проверяет, данные не выдаём
        log.info(f'IIN CHECK. SSO отклонил ИИН: {data.get("error")}')
        raise ValueError(data.get('error') or 'Неверно указан ИИН!')
    if resp.status_code != 200 or not isinstance(data.get('employee'), bool):
        log.error(f'IIN CHECK. SSO ответил {resp.status_code}: {data or resp.text[:200]}')
        raise AdUnavailable(f'SSO {resp.status_code}')

    log.info(f'IIN CHECK. сотрудник: {data["employee"]}')
    return data['employee']
