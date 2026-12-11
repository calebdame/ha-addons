# Audiobookshelf Panel

1. In Audiobookshelf, create an API key for each person.
2. Add one entry per Home Assistant user under **users** (`ha_user` = HA username or user id, `api_key` = that person's key) and set `abs_url`.
3. Start the add-on and open the sidebar panel. Users without a key see a 403 message.
