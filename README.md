# Arizona RP | Скрипты для администрирования

Файлы сохранены в кодировке CP-1251, поэтому в репозитории крякозябры. Для редактирования воспользуйтесь любым редактором, в котором можно менять кодировку.

## Список скриптов ([Установка](#install-point))

| Скрипт                                                | Команда       | Назначение                                        |
| ----------------------------------------------------- | ------------- | ------------------------------------------------- |
| [`beautifulcp.lua`](#beautifulcplua)                  | Автоматически | Изменяет цвет элементов диалога истории наказаний |
| [`warrender.lua`](#warrenderlua)                      | `/wrender`    | Рендер забитых каптов и стрел                     |
| [`propertywithouttax.lua`](#propertywithouttaxlua)    | `/properties` | Просмотр владельцев имущества, на которое не начисляется налог          |
| [`banners.lua`](#bannerslua)                          | `/banners`    | Удобный мониторинг баннеров                        |
| [`streamzone.lua`](#streamzonelua)                    | `/szone`      | Чекер зоны стрима                                  |
| [`checkuptopbusiness.lua`](#checkuptopbusinesslua)    | `/ccheck`     |  Проверка владельцев и заместителей топ бизнесо | 

---

# beautifulcp.lua -> [Скачать](https://raw.githubusercontent.com/syyaaxxlocker/adminScripts/refs/heads/main/scripts/beautifulcp.lua)

Автоматически изменяет цвет элементов диалога истории наказаний, делая интерфейс более удобным.

### До

![До](images/image-1.png)

### После

![После](images/image.png)

---

# warrender.lua -> [Скачать](https://raw.githubusercontent.com/syyaaxxlocker/adminScripts/refs/heads/main/scripts/warrender.lua)

**Команда активации:** `/wrender`

Скрипт отображает рендер забитых каптов и стрел, позволяя быстро получать необходимую информацию прямо в игре.

### Меню  

![Меню](images/image-2.png)

### Отображение  

![Отображение](images/image-3.png)

---

# propertywithouttax.lua -> [Скачать](https://raw.githubusercontent.com/syyaaxxlocker/adminScripts/refs/heads/main/scripts/propertywithouttax.lua)

**Команда активации:** `/properties`

Быстрый и удобный просмотр владельцев имущества, на которое не начисляется налог.

### Использование
1. Нажав на первую колонку таблицы скопируется ник. С остальными колонками думаю всё понятно.
2. [Склады] Для того, чтобы они появились в окне скрипта необходимо телепортироваться(зайти) в интерьер складского помещения.
3. [Квартиры] Для того, чтобы они появились в окне скрипта необходимо на ресепшене ЖК открыть информацию о квартирах.

### Меню

![alt text](images/image-4.png)

---
# banners.lua -> [Скачать](https://raw.githubusercontent.com/syyaaxxlocker/adminScripts/refs/heads/main/scripts/banners.lua)

**Команда активации:** `/banners`

Мониторинг баннеров на сервере. Удобная замена /apanel - Мониторинг баннеров.
> Примечание:  
> Не выводит баннеры с содержанием "Строка N" (Пустые баннеры)

### Меню

![alt text](images/image-5.png)

---
# streamzone.lua -> [Скачать](https://raw.githubusercontent.com/syyaaxxlocker/adminScripts/refs/heads/main/scripts/streamzone.lua)

**Команда активации:** `/szone`

Чекер зоны стрима

### Меню:  

![alt text](images/image-6.png)

### Отображение:

![alt text](images/image-7.png)

---
# checkuptopbusiness.lua -> [Скачать](https://raw.githubusercontent.com/syyaaxxlocker/adminScripts/refs/heads/main/scripts/checkuptopbusiness.lua)

**Команда активации:** `/ccheck`

Удобное получение владельцев и заместителей топ бизнесов. Возможность сохранять результат в csv формате для удобной вставки в таблицы.
Формат csv: id,owner,deputies

### Меню:
![alt text](images/image-8.png)
![alt text](images/image-9.png)
![alt text](images/image-10.png)
![alt text](images/image-11.png)

---
<a name="install-point"></a>
## Установка

1. Скачайте нужный Lua-скрипт.
2. Поместите его в папку moonloader в корне игры.
3. Перезапустите игру или используйте сочетание клавиш Ctrl + R в игре.

---