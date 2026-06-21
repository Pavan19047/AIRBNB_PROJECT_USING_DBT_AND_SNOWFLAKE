{%macro tag(col)%}
    CASE
        WHEN {{col}} < 100 THEN 'low'
        WHEN {{col}} < 200 THEN 'medium'
        WHEN {{col}} < 300 THEN 'high'
        ELSE 'very high'
    END
{%endmacro%}