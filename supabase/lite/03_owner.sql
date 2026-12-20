-- Inventory Plus Lite: create the owner account. psql asks for the name,
-- username and password in the terminal, so the password is never stored
-- in a file. It is saved hashed (sha256), the same way staff_create_v1 does.

\prompt 'Owner full name: ' owner_name
\prompt 'Owner username: ' owner_username
\prompt 'Owner password (it shows as you type): ' owner_password

insert into public.profiles (name, username, password, role, location_id)
select trim(:'owner_name'),
       trim(:'owner_username'),
       encode(extensions.digest(convert_to(:'owner_password', 'UTF8'), 'sha256'), 'hex'),
       'admin',
       id
from public.locations
where store_key = 'lite-main';

\unset owner_password
select username, role, 'owner account created' as result
from public.profiles where role = 'admin';
