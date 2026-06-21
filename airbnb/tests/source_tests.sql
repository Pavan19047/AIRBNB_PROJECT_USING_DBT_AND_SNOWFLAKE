{{config(severity='error')}}

SELECT
    1
FROM {{source('staging','bookings')}}
WHERE BOOKING_ID < 200