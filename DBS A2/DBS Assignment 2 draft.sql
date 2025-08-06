#Questions
#---------------------------------------------------------#
#Question 1
SELECT model_name, model_year, battery_capacity
FROM electric_vehicle
WHERE battery_capacity = (SELECT MAX(battery_capacity)
						  FROM electric_vehicle);
#---------------------------------------------------------#
#Question 2
SELECT station_id, state, postcode 
FROM charging_station
WHERE station_id IN (SELECT station_id
					FROM outlet 
                    WHERE charging_rate >= 100);
#---------------------------------------------------------#
#Question 3
SELECT charging_station.station_id
FROM charging_station LEFT JOIN facility ON charging_station.station_id = facility.station_id
WHERE facility.station_id IS NULL;
#---------------------------------------------------------#
#Question 4
SELECT 
	p.license_num, 
    p.person_name,
    COUNT(ev.vin) AS total_num_of_cars_with_no_charge_event_registered_to_person
FROM person AS p
JOIN electric_vehicle AS ev ON p.license_num = ev.license_num
LEFT JOIN charging_event AS ce ON ev.vin = ce.vin
WHERE ce.vin IS NULL
GROUP BY p.license_num, p.person_name
ORDER BY p.person_name ASC;
#---------------------------------------------------------#
#Question 5

SELECT DISTINCT c.facility_id
FROM coupon AS c
WHERE c.facility_id IS NOT NULL
#Nesting to filter out facilities that contain specific date
  AND c.facility_id NOT IN (
    SELECT DISTINCT c.facility_id
    FROM coupon AS c
    JOIN charging_event AS ce ON c.coupon_id = ce.coupon_id
    WHERE DATE(ce.requested_at) = '2025-01-01'
  );
#---------------------------------------------------------#
#Question 6
#Not sure if model_name and company_name should be same, 
#tested via ABN link and while company_name and model_name are 
#different, their ABN's are the same so I assume should be correct

SELECT 
	ev.model_name,
    ev.model_year,
    c.company_name,
    -- ev.abn AS EV_ABN,
    -- c.abn AS company_ABN
    ROUND(AVG(ce.kwh), 2) AS rounded_average_kwh
FROM charging_event AS ce
JOIN outlet AS o ON ce.outlet_number = o.outlet_number
JOIN electric_vehicle AS ev ON ce.vin = ev.vin
JOIN company AS c ON ev.abn = c.abn
WHERE o.charging_rate > 68
AND ce.kwh IS NOT NULL
-- Groupby groups vehicles that have the same name-year-company combination
GROUP BY ev.model_name, ev.model_year, c.company_name
HAVING AVG(ce.kwh)>50;

#---------------------------------------------------------#
#Question 7
SELECT 
COUNT(c.ABN) + COUNT(c.parent_abn) AS total_number_manufactured
FROM company AS c
JOIN electric_vehicle AS ev ON c.ABN = ev.ABN
WHERE c.ABN = 1 
OR c.parent_abn = 1;

SELECT COUNT(*) AS total_number_manufactured
FROM electric_vehicle
WHERE abn IN (SELECT abn FROM company
			 WHERE abn = 1
             OR parent_abn = 1 
             OR parent_abn IN (SELECT abn FROM company 
                               WHERE parent_abn = 1));
                               
SELECT COUNT(*) AS total_number_manufactured
FROM electric_vehicle AS ev 
WHERE ev.abn = 1
OR ev.abn IN (SELECT abn FROM company
			  WHERE parent_abn = 1
              OR parent_abn IN (SELECT abn FROM company 
                                WHERE parent_abn = 1));
#---------------------------------------------------------#
#Question 8
SELECT DISTINCT ce.vin
FROM charging_event AS ce
JOIN electric_vehicle AS ev ON ce.vin = ev.vin
WHERE ev.license_num NOT IN (SELECT ce2.license_num
							 FROM charging_event AS ce2
                             WHERE ce.vin = ce2.vin);

#---------------------------------------------------------#
#Question 9
SELECT DISTINCT ce.license_num, ce.vin
FROM charging_event AS ce
WHERE NOT EXISTS (SELECT o.outlet_number FROM outlet AS o
				  JOIN charging_station AS cs ON cs.station_id = o.station_id
                  JOIN company_owns_station AS own ON own.station_id = cs.station_id
                  JOIN electric_vehicle AS ev ON ev.vin = ce.vin
                  WHERE ev.abn = own.abn
                  AND cs.postcode > 2999
                  AND cs.postcode < 4000
				  AND NOT EXISTS (SELECT ce2.outlet_number FROM charging_event AS ce2
								  WHERE ce2.license_num = ce.license_num
                                  AND ce2.vin = ce.vin
                                  AND ce2.station_id = o.station_id
                                  AND ce2.outlet_number = o.outlet_number));
                                  
#---------------------------------------------------------#
#Question 10
SELECT ROUND(SUM(ce.kwh * o.price_kwh * (CASE WHEN ce.coupon_id IS NOT NULL THEN (SELECT discount FROM coupon WHERE coupon_id = ce.coupon_id) ELSE 1 END)),2) AS total_income
FROM charging_event AS ce
JOIN outlet AS o ON ce.station_id = o.station_id AND ce.outlet_number = o.outlet_number
JOIN charging_station AS cs ON ce.station_id = cs.station_id
WHERE o.outlet_number = 2
AND cs.street = '125 Collins Street'
AND cs.postcode = '3000'
AND ce.requested_at < '2025-02-01'
AND ce.requested_at >= '2025-01-01';