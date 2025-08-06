-- __/\\\\\\\\\\\__/\\\\\_____/\\\__/\\\\\\\\\\\\\\\____/\\\\\_________/\\\\\\\\\_________/\\\\\\\________/\\\\\\\________/\\\\\\\________/\\\\\\\\\\________________/\\\\\\\\\_______/\\\\\\\\\_____        
--  _\/////\\\///__\/\\\\\\___\/\\\_\/\\\///////////___/\\\///\\\_____/\\\///////\\\_____/\\\/////\\\____/\\\/////\\\____/\\\/////\\\____/\\\///////\\\_____________/\\\\\\\\\\\\\___/\\\///////\\\___       
--   _____\/\\\_____\/\\\/\\\__\/\\\_\/\\\____________/\\\/__\///\\\__\///______\//\\\___/\\\____\//\\\__/\\\____\//\\\__/\\\____\//\\\__\///______/\\\_____________/\\\/////////\\\_\///______\//\\\__      
--    _____\/\\\_____\/\\\//\\\_\/\\\_\/\\\\\\\\\\\___/\\\______\//\\\___________/\\\/___\/\\\_____\/\\\_\/\\\_____\/\\\_\/\\\_____\/\\\_________/\\\//_____________\/\\\_______\/\\\___________/\\\/___     
--     _____\/\\\_____\/\\\\//\\\\/\\\_\/\\\///////___\/\\\_______\/\\\________/\\\//_____\/\\\_____\/\\\_\/\\\_____\/\\\_\/\\\_____\/\\\________\////\\\____________\/\\\\\\\\\\\\\\\________/\\\//_____    
--      _____\/\\\_____\/\\\_\//\\\/\\\_\/\\\__________\//\\\______/\\\______/\\\//________\/\\\_____\/\\\_\/\\\_____\/\\\_\/\\\_____\/\\\___________\//\\\___________\/\\\/////////\\\_____/\\\//________   
--       _____\/\\\_____\/\\\__\//\\\\\\_\/\\\___________\///\\\__/\\\______/\\\/___________\//\\\____/\\\__\//\\\____/\\\__\//\\\____/\\\___/\\\______/\\\____________\/\\\_______\/\\\___/\\\/___________  
--        __/\\\\\\\\\\\_\/\\\___\//\\\\\_\/\\\_____________\///\\\\\/______/\\\\\\\\\\\\\\\__\///\\\\\\\/____\///\\\\\\\/____\///\\\\\\\/___\///\\\\\\\\\/_____________\/\\\_______\/\\\__/\\\\\\\\\\\\\\\_ 
--         _\///////////__\///_____\/////__\///________________\/////_______\///////////////_____\///////________\///////________\///////_______\/////////_______________\///________\///__\///////////////__

-- Your Name: Debao Li
-- Your Student Number: 1624858
-- By submitting, you declare that this work was completed entirely by yourself.

-- ____________________________________________________________________________________________________________________________________________________________________________________________________________
-- BEGIN Q1

-- MAX() ensures that if there is a tie, all results will be showcased
SELECT model_name, model_year, battery_capacity
FROM electric_vehicle
WHERE battery_capacity = (SELECT MAX(battery_capacity)
						  FROM electric_vehicle);
                          
-- END Q1
-- ____________________________________________________________________________________________________________________________________________________________________________________________________________
-- BEGIN Q2

-- SELECT DISTINCT ensures that same stations are not repeated multiple times
SELECT DISTINCT cs.station_id, cs.state, cs.postcode 
FROM charging_station AS cs 
JOIN outlet AS o ON cs.station_id = o.station_id
WHERE o.charging_rate >= 100
ORDER BY cs.station_id ASC;
                 
-- END Q2
-- ____________________________________________________________________________________________________________________________________________________________________________________________________________
-- BEGIN Q3

-- Left join used to include stations that are also null
SELECT cs.station_id
FROM charging_station AS cs
LEFT JOIN facility AS f ON cs.station_id = f.station_id
WHERE f.station_id IS NULL;

-- END Q3
-- ____________________________________________________________________________________________________________________________________________________________________________________________________________
-- BEGIN Q4

-- Left join used to keep vehicles without charging events
SELECT p.license_num AS license_number, p.person_name AS name, COUNT(ev.vin) AS total_num_of_cars_with_no_charge_event_registered_to_person
FROM person AS p
JOIN electric_vehicle AS ev ON p.license_num = ev.license_num
LEFT JOIN charging_event AS ce ON ev.vin = ce.vin
WHERE ce.vin IS NULL
GROUP BY p.license_num, p.person_name
ORDER BY p.person_name ASC;

-- END Q4
-- ____________________________________________________________________________________________________________________________________________________________________________________________________________
-- BEGIN Q5

-- Selects distinct facilities that issued coupons and excluded facilities where coupons were redeemed on 2025-01-01
SELECT DISTINCT c.facility_id
FROM coupon AS c
WHERE c.facility_id IS NOT NULL
AND c.facility_id NOT IN (SELECT DISTINCT c.facility_id
						  FROM coupon AS c
						  JOIN charging_event AS ce ON c.coupon_id = ce.coupon_id
						  WHERE DATE(ce.requested_at) = '2025-01-01');

-- END Q5
-- ____________________________________________________________________________________________________________________________________________________________________________________________________________
-- BEGIN Q6

-- Groupby groups vehicles that have the same name-year-company combination 
SELECT ev.model_name, ev.model_year, c.company_name, ROUND(AVG(ce.kwh), 2) AS rounded_average_kwh
FROM charging_event AS ce
JOIN outlet AS o ON ce.outlet_number = o.outlet_number
JOIN electric_vehicle AS ev ON ce.vin = ev.vin
JOIN company AS c ON ev.abn = c.abn
WHERE o.charging_rate > 68
AND ce.kwh IS NOT NULL
GROUP BY ev.model_name, ev.model_year, c.company_name
HAVING AVG(ce.kwh)>50;

-- END Q6
-- ____________________________________________________________________________________________________________________________________________________________________________________________________________
-- BEGIN Q7

-- Used nested SELECT queries to obtain child and grandchild companies
SELECT COUNT(*) AS total_number_manufactured
FROM electric_vehicle AS ev 
WHERE ev.abn = 1
OR ev.abn IN (SELECT abn FROM company
			  WHERE parent_abn = 1
              OR parent_abn IN (SELECT abn FROM company 
                                WHERE parent_abn = 1));

-- END Q7
-- ____________________________________________________________________________________________________________________________________________________________________________________________________________
-- BEGIN Q8

-- Selects vehicles where the person charging the vehicle is never the owner 
SELECT DISTINCT ce.vin AS VIN
FROM charging_event AS ce
JOIN electric_vehicle AS ev ON ce.vin = ev.vin
WHERE ce.vin NOT IN (SELECT ce2.vin FROM charging_event AS ce2
					 JOIN electric_vehicle AS ev2 ON ce2.vin = ev2.vin
					 WHERE ce2.license_num = ev2.license_num);                             

-- END Q8
-- ____________________________________________________________________________________________________________________________________________________________________________________________________________
-- BEGIN Q9

-- Outer "not exist" checks if the selected person did not miss any outlets at all
-- Inner "not exist" checks if the person did not charge at one specific outlet
SELECT DISTINCT ce.license_num AS license_number, ce.vin AS VIN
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

-- END Q9
-- ____________________________________________________________________________________________________________________________________________________________________________________________________________
-- BEGIN Q10

-- c.discount is applied if and only if there was a discount present, if not, 
-- its multiplier value will be 1 to ensure SUM has a final value
SELECT ROUND(SUM(ce.kwh * o.price_kwh * (CASE WHEN ce.coupon_id IS NOT NULL THEN (SELECT discount FROM coupon WHERE coupon_id = ce.coupon_id) ELSE 1 END)),2) AS total_income
FROM charging_event AS ce
JOIN outlet AS o ON ce.station_id = o.station_id AND ce.outlet_number = o.outlet_number
JOIN charging_station AS cs ON ce.station_id = cs.station_id
WHERE o.outlet_number = 2
AND cs.street = '125 Collins Street'
AND cs.postcode = '3000'
AND ce.requested_at < '2025-02-01'
AND ce.requested_at >= '2025-01-01';

-- END Q10
-- ____________________________________________________________________________________________________________________________________________________________________________________________________________
-- END OF ASSIGNMENT Do not write below this line