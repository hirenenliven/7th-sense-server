-- 7th Sense database: the complete structure (tables, indexes, functions, triggers, the
-- machine_telementry hypertable) as of migration 041, the shared master data (roles, machine_modes,
-- cnc_variables, cnc_variable_addresses, brands, controllers, models, categories, products,
-- countries, states, machine_accuracies, maintenance_tasks) and one login: superadmin / password123
-- (change it after the first login). No customer data.
--
-- Loaded automatically by docker/db-init/10-init-7th-sense.sh when the db container starts with an
-- empty volume, between timescaledb_pre_restore() and timescaledb_post_restore() (ADR 0032).
-- Migrations added after 041 are run by hand on existing databases; regenerate this file so new
-- installs get them too.

--
-- PostgreSQL database dump
--

\restrict ZNjbNdDqQqs2h5RlGtY34Yk1s7FSB6Va1GRg5wTZSU2dtFVhEyjqi6oOHFF7gnj

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: timescaledb; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS timescaledb WITH SCHEMA public;


--
-- Name: notify_cnc_config_changed(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.notify_cnc_config_changed() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    row_data RECORD;
BEGIN
    IF TG_OP = 'DELETE' THEN
        row_data := OLD;
    ELSE
        row_data := NEW;
    END IF;

    IF TG_TABLE_NAME = 'machine_variables' THEN
        PERFORM pg_notify('cnc_config_changed', 'machine:' || row_data.machine_id);
    ELSE
        PERFORM pg_notify('cnc_config_changed', 'variables');
    END IF;
    RETURN row_data;
END;
$$;


ALTER FUNCTION public.notify_cnc_config_changed() OWNER TO postgres;

--
-- Name: notify_machines_changed(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.notify_machines_changed() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        PERFORM pg_notify('machines_changed', OLD.id::text);
        RETURN OLD;
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF NEW.is_monitor THEN
            PERFORM pg_notify('machines_changed', NEW.id::text);
        END IF;
        RETURN NEW;
    END IF;

    IF (NEW.is_monitor, NEW.is_deleted, NEW.status, NEW.live_ip, NEW.port, NEW.username,
        NEW.password, NEW.brand_id, NEW.controller_id, NEW.controller_version_type)
       IS DISTINCT FROM
       (OLD.is_monitor, OLD.is_deleted, OLD.status, OLD.live_ip, OLD.port, OLD.username,
        OLD.password, OLD.brand_id, OLD.controller_id, OLD.controller_version_type) THEN
        PERFORM pg_notify('machines_changed', NEW.id::text);
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.notify_machines_changed() OWNER TO postgres;

--
-- Name: update_updated_at_column(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.update_updated_at_column() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.update_updated_at_column() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: addresses; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.addresses (
    id integer NOT NULL,
    user_id integer,
    address_type character varying(20) DEFAULT 'home'::character varying,
    address_line1 character varying(255),
    address_line2 character varying(255),
    city character varying(100),
    pin_code character varying(20),
    contact_person character varying(100),
    contact_phone character varying(20),
    is_default boolean DEFAULT false,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    country_name character varying(100),
    state_name character varying(100)
);


ALTER TABLE public.addresses OWNER TO postgres;

--
-- Name: addresses_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.addresses_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.addresses_id_seq OWNER TO postgres;

--
-- Name: addresses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.addresses_id_seq OWNED BY public.addresses.id;


--
-- Name: auth_tokens; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.auth_tokens (
    id integer NOT NULL,
    user_id integer,
    token character varying(255) NOT NULL,
    token_type character varying(20) NOT NULL,
    device_type character varying(50),
    device_info character varying(255),
    expires_at timestamp without time zone,
    last_used_at timestamp without time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    impersonated_by integer,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    ip_address character varying(45),
    revoked_at timestamp with time zone,
    revoked_by integer,
    revoke_reason character varying(50),
    CONSTRAINT auth_tokens_status_check CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'logged_out'::character varying, 'revoked'::character varying, 'expired'::character varying])::text[])))
);


ALTER TABLE public.auth_tokens OWNER TO postgres;

--
-- Name: auth_tokens_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.auth_tokens_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.auth_tokens_id_seq OWNER TO postgres;

--
-- Name: auth_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.auth_tokens_id_seq OWNED BY public.auth_tokens.id;


--
-- Name: branches; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.branches (
    id integer NOT NULL,
    code character varying(50) NOT NULL,
    name character varying(100) NOT NULL,
    email character varying(100),
    address text,
    customer_id integer,
    gst_number character varying(30),
    pan_number character varying(30),
    status character varying(20) DEFAULT 'active'::character varying,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    user_city_id integer
);


ALTER TABLE public.branches OWNER TO postgres;

--
-- Name: branches_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.branches_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.branches_id_seq OWNER TO postgres;

--
-- Name: branches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.branches_id_seq OWNED BY public.branches.id;


--
-- Name: brands; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.brands (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    code character varying(50),
    description text,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.brands OWNER TO postgres;

--
-- Name: brands_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.brands_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.brands_id_seq OWNER TO postgres;

--
-- Name: brands_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.brands_id_seq OWNED BY public.brands.id;


--
-- Name: breaks; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.breaks (
    id integer NOT NULL,
    user_id integer NOT NULL,
    name character varying(100) NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    shift_id integer,
    CONSTRAINT breaks_check CHECK ((end_time <> start_time))
);


ALTER TABLE public.breaks OWNER TO postgres;

--
-- Name: breaks_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.breaks_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.breaks_id_seq OWNER TO postgres;

--
-- Name: breaks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.breaks_id_seq OWNED BY public.breaks.id;


--
-- Name: categories; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.categories (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    code character varying(50),
    description text,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.categories OWNER TO postgres;

--
-- Name: categories_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.categories_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.categories_id_seq OWNER TO postgres;

--
-- Name: categories_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.categories_id_seq OWNED BY public.categories.id;


--
-- Name: category_machines; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.category_machines (
    id integer NOT NULL,
    category_id integer,
    machine_id integer,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.category_machines OWNER TO postgres;

--
-- Name: category_machines_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.category_machines_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.category_machines_id_seq OWNER TO postgres;

--
-- Name: category_machines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.category_machines_id_seq OWNED BY public.category_machines.id;


--
-- Name: clienteles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.clienteles (
    id integer NOT NULL,
    user_id integer NOT NULL,
    client_code character varying(50) NOT NULL,
    name character varying(250) NOT NULL,
    email character varying(255),
    contact_number character varying(20) NOT NULL,
    address character varying(250) NOT NULL,
    country_name character varying(100) CONSTRAINT clienteles_country_code_not_null NOT NULL,
    state_name character varying(100) CONSTRAINT clienteles_state_code_not_null NOT NULL,
    city character varying(100) NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.clienteles OWNER TO postgres;

--
-- Name: clienteles_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.clienteles_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.clienteles_id_seq OWNER TO postgres;

--
-- Name: clienteles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.clienteles_id_seq OWNED BY public.clienteles.id;


--
-- Name: cnc_variable_addresses; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cnc_variable_addresses (
    id integer NOT NULL,
    variable_id integer NOT NULL,
    cnc_engine smallint NOT NULL,
    controller_version_type smallint,
    source character varying(10) NOT NULL,
    address character varying(255) NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT cnc_variable_addresses_engine_check CHECK (((cnc_engine >= 0) AND (cnc_engine <= 4))),
    CONSTRAINT cnc_variable_addresses_source_check CHECK (((source)::text = ANY (ARRAY[('snapshot'::character varying)::text, ('plc'::character varying)::text, ('nc'::character varying)::text])))
);


ALTER TABLE public.cnc_variable_addresses OWNER TO postgres;

--
-- Name: cnc_variable_addresses_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cnc_variable_addresses_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cnc_variable_addresses_id_seq OWNER TO postgres;

--
-- Name: cnc_variable_addresses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cnc_variable_addresses_id_seq OWNED BY public.cnc_variable_addresses.id;


--
-- Name: cnc_variables; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cnc_variables (
    id integer NOT NULL,
    code character varying(50) NOT NULL,
    name character varying(100) NOT NULL,
    data_type character varying(10) DEFAULT 'number'::character varying NOT NULL,
    unit character varying(20),
    category character varying(20) DEFAULT 'process'::character varying NOT NULL,
    store_mode smallint DEFAULT 1 NOT NULL,
    deadband double precision,
    min_interval_ms integer DEFAULT 0 NOT NULL,
    remarks character varying(250),
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT cnc_variables_category_check CHECK (((category)::text = ANY (ARRAY[('state'::character varying)::text, ('process'::character varying)::text, ('health'::character varying)::text, ('alarm'::character varying)::text]))),
    CONSTRAINT cnc_variables_data_type_check CHECK (((data_type)::text = ANY (ARRAY[('number'::character varying)::text, ('bool'::character varying)::text, ('text'::character varying)::text]))),
    CONSTRAINT cnc_variables_deadband_check CHECK (((deadband IS NULL) OR (deadband >= (0)::double precision))),
    CONSTRAINT cnc_variables_min_interval_check CHECK ((min_interval_ms >= 0)),
    CONSTRAINT cnc_variables_store_mode_check CHECK (((store_mode >= 0) AND (store_mode <= 3)))
);


ALTER TABLE public.cnc_variables OWNER TO postgres;

--
-- Name: company_profiles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.company_profiles (
    id integer NOT NULL,
    user_id integer,
    gst_number character varying(30),
    pan_number character varying(30),
    website character varying(255),
    finix_id integer,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    company_name character varying(150)
);


ALTER TABLE public.company_profiles OWNER TO postgres;

--
-- Name: company_profiles_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.company_profiles_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.company_profiles_id_seq OWNER TO postgres;

--
-- Name: company_profiles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.company_profiles_id_seq OWNED BY public.company_profiles.id;


--
-- Name: controller_products; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.controller_products (
    id integer NOT NULL,
    controller_id integer,
    product_id integer,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.controller_products OWNER TO postgres;

--
-- Name: controller_products_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.controller_products_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.controller_products_id_seq OWNER TO postgres;

--
-- Name: controller_products_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.controller_products_id_seq OWNED BY public.controller_products.id;


--
-- Name: controllers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.controllers (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    brand_id integer,
    description text,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    cnc_engine smallint,
    CONSTRAINT controllers_cnc_engine_check CHECK (((cnc_engine >= 0) AND (cnc_engine <= 4)))
);


ALTER TABLE public.controllers OWNER TO postgres;

--
-- Name: controllers_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.controllers_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.controllers_id_seq OWNER TO postgres;

--
-- Name: controllers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.controllers_id_seq OWNED BY public.controllers.id;


--
-- Name: countries; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.countries (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    code character varying(3) NOT NULL,
    phone_code character varying(10) NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.countries OWNER TO postgres;

--
-- Name: countries_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.countries_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.countries_id_seq OWNER TO postgres;

--
-- Name: countries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.countries_id_seq OWNED BY public.countries.id;


--
-- Name: downtime_reasons; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.downtime_reasons (
    id integer NOT NULL,
    user_id integer NOT NULL,
    reason_code character varying(10),
    reason character varying(50) NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.downtime_reasons OWNER TO postgres;

--
-- Name: downtime_reasons_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.downtime_reasons_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.downtime_reasons_id_seq OWNER TO postgres;

--
-- Name: downtime_reasons_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.downtime_reasons_id_seq OWNED BY public.downtime_reasons.id;


--
-- Name: holidays; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.holidays (
    id integer NOT NULL,
    user_id integer NOT NULL,
    holiday_type character varying(10) NOT NULL,
    name character varying(100),
    start_date date,
    end_date date,
    week_day smallint,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT holidays_holiday_type_check CHECK (((holiday_type)::text = ANY (ARRAY[('holiday'::character varying)::text, ('week_off'::character varying)::text]))),
    CONSTRAINT holidays_kind_check CHECK (((((holiday_type)::text = 'holiday'::text) AND (name IS NOT NULL) AND (start_date IS NOT NULL) AND (end_date IS NOT NULL) AND (end_date >= start_date) AND (week_day IS NULL)) OR (((holiday_type)::text = 'week_off'::text) AND ((week_day >= 1) AND (week_day <= 7)) AND (start_date IS NULL) AND (end_date IS NULL))))
);


ALTER TABLE public.holidays OWNER TO postgres;

--
-- Name: holidays_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.holidays_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.holidays_id_seq OWNER TO postgres;

--
-- Name: holidays_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.holidays_id_seq OWNED BY public.holidays.id;


--
-- Name: idle_reasons; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.idle_reasons (
    id integer NOT NULL,
    user_id integer NOT NULL,
    reason_code character varying(10),
    reason character varying(50) NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.idle_reasons OWNER TO postgres;

--
-- Name: idle_reasons_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.idle_reasons_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.idle_reasons_id_seq OWNER TO postgres;

--
-- Name: idle_reasons_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.idle_reasons_id_seq OWNED BY public.idle_reasons.id;


--
-- Name: licence_keys; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.licence_keys (
    id integer NOT NULL,
    user_id integer NOT NULL,
    licence_key character varying(30) NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    duration character varying(20) NOT NULL,
    expires_on date
);


ALTER TABLE public.licence_keys OWNER TO postgres;

--
-- Name: licence_keys_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.licence_keys_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.licence_keys_id_seq OWNER TO postgres;

--
-- Name: licence_keys_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.licence_keys_id_seq OWNED BY public.licence_keys.id;


--
-- Name: machine_accuracies; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.machine_accuracies (
    id integer NOT NULL,
    name character varying(50) NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.machine_accuracies OWNER TO postgres;

--
-- Name: machine_accuracies_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.machine_accuracies_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.machine_accuracies_id_seq OWNER TO postgres;

--
-- Name: machine_accuracies_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.machine_accuracies_id_seq OWNED BY public.machine_accuracies.id;


--
-- Name: machine_cycles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.machine_cycles (
    id bigint NOT NULL,
    machine_id integer NOT NULL,
    program_name character varying(64),
    schedule_item_id integer,
    part_id integer,
    process_id integer,
    shift_id integer,
    shift_date date,
    standard_cycle_sec integer,
    status character varying(20) DEFAULT 'running'::character varying NOT NULL,
    end_reason character varying(30),
    started_at timestamp with time zone NOT NULL,
    ended_at timestamp with time zone,
    production_sec integer DEFAULT 0 NOT NULL,
    hold_sec integer DEFAULT 0 NOT NULL,
    downtime_sec integer DEFAULT 0 NOT NULL,
    offline_sec integer DEFAULT 0 NOT NULL,
    loading_sec integer,
    part_count_start integer,
    part_count_end integer,
    parts_made integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT machine_cycles_end_reason_check CHECK (((end_reason IS NULL) OR (((status)::text = 'completed'::text) AND ((end_reason)::text = ANY ((ARRAY['part_count'::character varying, 'program_loop'::character varying, 'program_end'::character varying])::text[]))) OR (((status)::text = 'unfinished'::text) AND ((end_reason)::text = ANY ((ARRAY['alarm_reset'::character varying, 'operator_reset'::character varying, 'program_changed'::character varying, 'offline_reset'::character varying, 'collector_stop'::character varying, 'timeout'::character varying])::text[]))))),
    CONSTRAINT machine_cycles_open_check CHECK (((((status)::text = 'running'::text) = (ended_at IS NULL)) AND (((status)::text = 'running'::text) = (end_reason IS NULL)))),
    CONSTRAINT machine_cycles_parts_made_check CHECK ((parts_made >= 0)),
    CONSTRAINT machine_cycles_period_check CHECK (((ended_at IS NULL) OR (ended_at >= started_at))),
    CONSTRAINT machine_cycles_seconds_check CHECK (((production_sec >= 0) AND (hold_sec >= 0) AND (downtime_sec >= 0) AND (offline_sec >= 0) AND ((loading_sec IS NULL) OR (loading_sec >= 0)) AND ((standard_cycle_sec IS NULL) OR (standard_cycle_sec >= 0)))),
    CONSTRAINT machine_cycles_status_check CHECK (((status)::text = ANY ((ARRAY['running'::character varying, 'completed'::character varying, 'unfinished'::character varying])::text[])))
);


ALTER TABLE public.machine_cycles OWNER TO postgres;

--
-- Name: machine_cycles_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.machine_cycles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.machine_cycles_id_seq OWNER TO postgres;

--
-- Name: machine_cycles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.machine_cycles_id_seq OWNED BY public.machine_cycles.id;


--
-- Name: machine_events; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.machine_events (
    id bigint NOT NULL,
    machine_id integer,
    collector_shard smallint,
    event_type character varying(30) NOT NULL,
    code integer,
    message text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT machine_events_event_type_check CHECK (((event_type)::text = ANY (ARRAY[('collector_start'::character varying)::text, ('collector_stop'::character varying)::text, ('values_dropped'::character varying)::text, ('config_error'::character varying)::text, ('connect_ok'::character varying)::text, ('connect_failed'::character varying)::text, ('disconnected'::character varying)::text, ('stale'::character varying)::text, ('reconnect'::character varying)::text, ('dll_error'::character varying)::text, ('alarm_on'::character varying)::text, ('alarm_off'::character varying)::text, ('emergency_on'::character varying)::text, ('emergency_off'::character varying)::text])))
);


ALTER TABLE public.machine_events OWNER TO postgres;

--
-- Name: machine_events_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.machine_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.machine_events_id_seq OWNER TO postgres;

--
-- Name: machine_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.machine_events_id_seq OWNED BY public.machine_events.id;


--
-- Name: machine_live_status; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.machine_live_status (
    machine_id integer NOT NULL,
    collector_shard smallint,
    is_connected boolean DEFAULT false NOT NULL,
    mode_id integer,
    connected_since timestamp with time zone,
    last_seen_at timestamp with time zone,
    last_change_at timestamp with time zone,
    sample_ts timestamp with time zone,
    missing_nodes text,
    callback_count bigint DEFAULT 0 NOT NULL,
    stored_count bigint DEFAULT 0 NOT NULL,
    dropped_count bigint DEFAULT 0 NOT NULL,
    error_count bigint DEFAULT 0 NOT NULL,
    last_error text,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.machine_live_status OWNER TO postgres;

--
-- Name: machine_mode_log; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.machine_mode_log (
    id bigint NOT NULL,
    machine_id integer NOT NULL,
    mode_id integer NOT NULL,
    program_name character varying(64),
    started_at timestamp with time zone NOT NULL,
    ended_at timestamp with time zone,
    duration_sec integer,
    CONSTRAINT machine_mode_log_period_check CHECK (((ended_at IS NULL) OR (ended_at >= started_at)))
);


ALTER TABLE public.machine_mode_log OWNER TO postgres;

--
-- Name: machine_mode_log_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.machine_mode_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.machine_mode_log_id_seq OWNER TO postgres;

--
-- Name: machine_mode_log_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.machine_mode_log_id_seq OWNED BY public.machine_mode_log.id;


--
-- Name: machine_mode_reasons; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.machine_mode_reasons (
    id bigint NOT NULL,
    mode_log_id bigint NOT NULL,
    downtime_reason_id integer,
    idle_reason_id integer,
    started_at timestamp with time zone NOT NULL,
    ended_at timestamp with time zone NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT machine_mode_reasons_one_reason_check CHECK ((num_nonnulls(downtime_reason_id, idle_reason_id) = 1)),
    CONSTRAINT machine_mode_reasons_period_check CHECK ((ended_at > started_at))
);


ALTER TABLE public.machine_mode_reasons OWNER TO postgres;

--
-- Name: machine_mode_reasons_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.machine_mode_reasons_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.machine_mode_reasons_id_seq OWNER TO postgres;

--
-- Name: machine_mode_reasons_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.machine_mode_reasons_id_seq OWNED BY public.machine_mode_reasons.id;


--
-- Name: machine_modes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.machine_modes (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    mode_for character varying(10) NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT machine_modes_mode_for_check CHECK (((mode_for)::text = ANY (ARRAY[('machine'::character varying)::text, ('user'::character varying)::text])))
);


ALTER TABLE public.machine_modes OWNER TO postgres;

--
-- Name: machines; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.machines (
    id integer NOT NULL,
    user_id integer,
    machine_type_id integer,
    product_id integer,
    name character varying(50) NOT NULL,
    serial_number character varying(50) NOT NULL,
    live_ip character varying(20) NOT NULL,
    port integer NOT NULL,
    username character varying(15) NOT NULL,
    password character varying(255) NOT NULL,
    local_ip character varying(20) NOT NULL,
    brand_id integer,
    controller_id integer,
    controller_version character varying(10) NOT NULL,
    accuracy_id integer,
    line_id integer,
    installation_date date NOT NULL,
    bill_date date,
    warranty_date date,
    amc character varying(50),
    is_insured boolean DEFAULT false NOT NULL,
    online_status boolean DEFAULT false NOT NULL,
    maintenance_required boolean DEFAULT false NOT NULL,
    hourly_cost numeric(10,2) NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    is_monitor boolean DEFAULT false NOT NULL,
    online_date date,
    offline_date timestamp with time zone,
    mode_id integer,
    controller_version_type integer,
    health_ids character varying(100),
    longitude character varying(50),
    latitude character varying(50),
    cycle_analysis boolean DEFAULT false NOT NULL,
    machine_system_type character varying(20) DEFAULT 'NewPlc'::character varying NOT NULL,
    security_mode character varying(20) DEFAULT 'Basic256Sha256'::character varying NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    model_id integer,
    user_country_id integer,
    user_state_id integer,
    user_city_id integer,
    branch_id integer,
    user_location_id integer,
    user_shop_id integer,
    user_cell_id integer,
    user_supervisor_id integer,
    CONSTRAINT machines_one_organization_level CHECK ((num_nonnulls(user_country_id, user_state_id, user_city_id, branch_id, user_location_id, user_shop_id, line_id, user_cell_id, user_supervisor_id) <= 1))
);


ALTER TABLE public.machines OWNER TO postgres;

--
-- Name: user_cell; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_cell (
    id integer NOT NULL,
    user_id integer NOT NULL,
    user_line_id integer NOT NULL,
    name character varying(100) NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.user_cell OWNER TO postgres;

--
-- Name: user_city; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_city (
    id integer NOT NULL,
    user_id integer NOT NULL,
    user_state_id integer NOT NULL,
    name character varying(100) NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.user_city OWNER TO postgres;

--
-- Name: user_country; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_country (
    id integer NOT NULL,
    user_id integer NOT NULL,
    name character varying(100) NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.user_country OWNER TO postgres;

--
-- Name: user_line; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_line (
    id integer NOT NULL,
    user_id integer NOT NULL,
    user_shop_id integer NOT NULL,
    name character varying(100) NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.user_line OWNER TO postgres;

--
-- Name: user_location; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_location (
    id integer NOT NULL,
    user_id integer NOT NULL,
    name character varying(100) NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    branch_id integer NOT NULL
);


ALTER TABLE public.user_location OWNER TO postgres;

--
-- Name: user_shop; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_shop (
    id integer NOT NULL,
    user_id integer NOT NULL,
    user_location_id integer NOT NULL,
    name character varying(100) NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.user_shop OWNER TO postgres;

--
-- Name: user_state; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_state (
    id integer NOT NULL,
    user_id integer NOT NULL,
    user_country_id integer NOT NULL,
    name character varying(100) NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.user_state OWNER TO postgres;

--
-- Name: user_supervisor; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_supervisor (
    id integer NOT NULL,
    user_id integer NOT NULL,
    user_cell_id integer NOT NULL,
    name character varying(100) NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.user_supervisor OWNER TO postgres;

--
-- Name: machine_organization_paths; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.machine_organization_paths AS
 SELECT m.id AS machine_id,
    co.id AS user_country_id,
    co.name AS user_country_name,
    st.id AS user_state_id,
    st.name AS user_state_name,
    ci.id AS user_city_id,
    ci.name AS user_city_name,
    br.id AS branch_id,
    br.name AS branch_name,
    lo.id AS user_location_id,
    lo.name AS user_location_name,
    sh.id AS user_shop_id,
    sh.name AS user_shop_name,
    li.id AS user_line_id,
    li.name AS user_line_name,
    ce.id AS user_cell_id,
    ce.name AS user_cell_name,
    su.id AS user_supervisor_id,
    su.name AS user_supervisor_name
   FROM (((((((((public.machines m
     LEFT JOIN public.user_supervisor su ON ((su.id = m.user_supervisor_id)))
     LEFT JOIN public.user_cell ce ON ((ce.id = COALESCE(m.user_cell_id, su.user_cell_id))))
     LEFT JOIN public.user_line li ON ((li.id = COALESCE(m.line_id, ce.user_line_id))))
     LEFT JOIN public.user_shop sh ON ((sh.id = COALESCE(m.user_shop_id, li.user_shop_id))))
     LEFT JOIN public.user_location lo ON ((lo.id = COALESCE(m.user_location_id, sh.user_location_id))))
     LEFT JOIN public.branches br ON ((br.id = COALESCE(m.branch_id, lo.branch_id))))
     LEFT JOIN public.user_city ci ON ((ci.id = COALESCE(m.user_city_id, br.user_city_id))))
     LEFT JOIN public.user_state st ON ((st.id = COALESCE(m.user_state_id, ci.user_state_id))))
     LEFT JOIN public.user_country co ON ((co.id = COALESCE(m.user_country_id, st.user_country_id))));


ALTER VIEW public.machine_organization_paths OWNER TO postgres;

--
-- Name: machine_telementry; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.machine_telementry (
    machine_id integer NOT NULL,
    variable_id integer NOT NULL,
    value double precision,
    recorded_at timestamp with time zone NOT NULL
);


ALTER TABLE public.machine_telementry OWNER TO postgres;

--
-- Name: machine_variable_values; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.machine_variable_values (
    machine_id integer NOT NULL,
    variable_id integer NOT NULL,
    value double precision,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
)
WITH (fillfactor='80');


ALTER TABLE public.machine_variable_values OWNER TO postgres;

--
-- Name: machine_variables; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.machine_variables (
    id integer NOT NULL,
    machine_id integer NOT NULL,
    is_enabled boolean DEFAULT true NOT NULL,
    source character varying(10),
    address character varying(255),
    deadband double precision,
    min_interval_ms integer,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT machine_variables_address_check CHECK (((source IS NULL) = (address IS NULL))),
    CONSTRAINT machine_variables_deadband_check CHECK (((deadband IS NULL) OR (deadband >= (0)::double precision))),
    CONSTRAINT machine_variables_min_interval_check CHECK (((min_interval_ms IS NULL) OR (min_interval_ms >= 0))),
    CONSTRAINT machine_variables_source_check CHECK (((source IS NULL) OR ((source)::text = ANY (ARRAY[('snapshot'::character varying)::text, ('plc'::character varying)::text, ('nc'::character varying)::text]))))
);


ALTER TABLE public.machine_variables OWNER TO postgres;

--
-- Name: machines_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.machines_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.machines_id_seq OWNER TO postgres;

--
-- Name: machines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.machines_id_seq OWNED BY public.machines.id;


--
-- Name: maintenance_tasks; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.maintenance_tasks (
    id integer NOT NULL,
    description character varying(100) NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT maintenance_tasks_status_check CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'inactive'::character varying])::text[])))
);


ALTER TABLE public.maintenance_tasks OWNER TO postgres;

--
-- Name: maintenance_tasks_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.maintenance_tasks_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.maintenance_tasks_id_seq OWNER TO postgres;

--
-- Name: maintenance_tasks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.maintenance_tasks_id_seq OWNED BY public.maintenance_tasks.id;


--
-- Name: models; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.models (
    id integer NOT NULL,
    controller_id integer NOT NULL,
    name character varying(100) NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.models OWNER TO postgres;

--
-- Name: models_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.models_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.models_id_seq OWNER TO postgres;

--
-- Name: models_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.models_id_seq OWNED BY public.models.id;


--
-- Name: operator_tasks; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.operator_tasks (
    id integer NOT NULL,
    user_id integer NOT NULL,
    model_id integer,
    maintenance_task_id integer NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.operator_tasks OWNER TO postgres;

--
-- Name: operator_tasks_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.operator_tasks_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.operator_tasks_id_seq OWNER TO postgres;

--
-- Name: operator_tasks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.operator_tasks_id_seq OWNED BY public.operator_tasks.id;


--
-- Name: organization_paths; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.organization_paths AS
 SELECT co.user_id,
    co.id AS user_country_id,
    st.id AS user_state_id,
    ci.id AS user_city_id,
    br.id AS branch_id,
    lo.id AS user_location_id,
    sh.id AS user_shop_id,
    li.id AS user_line_id
   FROM ((((((public.user_country co
     LEFT JOIN public.user_state st ON (((st.user_country_id = co.id) AND (st.user_id = co.user_id) AND (st.is_deleted = false))))
     LEFT JOIN public.user_city ci ON (((ci.user_state_id = st.id) AND (ci.user_id = co.user_id) AND (ci.is_deleted = false))))
     LEFT JOIN public.branches br ON (((br.user_city_id = ci.id) AND (br.is_deleted = false))))
     LEFT JOIN public.user_location lo ON (((lo.branch_id = br.id) AND (lo.user_id = co.user_id) AND (lo.is_deleted = false))))
     LEFT JOIN public.user_shop sh ON (((sh.user_location_id = lo.id) AND (sh.user_id = co.user_id) AND (sh.is_deleted = false))))
     LEFT JOIN public.user_line li ON (((li.user_shop_id = sh.id) AND (li.user_id = co.user_id) AND (li.is_deleted = false))))
  WHERE (co.is_deleted = false);


ALTER VIEW public.organization_paths OWNER TO postgres;

--
-- Name: part_process_machines; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.part_process_machines (
    id integer NOT NULL,
    process_id integer NOT NULL,
    machine_id integer NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.part_process_machines OWNER TO postgres;

--
-- Name: part_process_machines_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.part_process_machines_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.part_process_machines_id_seq OWNER TO postgres;

--
-- Name: part_process_machines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.part_process_machines_id_seq OWNED BY public.part_process_machines.id;


--
-- Name: part_processes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.part_processes (
    id integer NOT NULL,
    part_id integer NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    process character varying(100) NOT NULL,
    program_name character varying(100) NOT NULL,
    drawing_no character varying(100) NOT NULL,
    drawing_revision_no character varying(100) NOT NULL,
    drawing_file character varying(100) NOT NULL,
    drawing_name character varying(255) NOT NULL,
    accuracy_id integer NOT NULL,
    setup_time integer DEFAULT 0 NOT NULL,
    cycle_time integer NOT NULL,
    loading_time integer DEFAULT 0 NOT NULL,
    production_time integer DEFAULT 0 NOT NULL,
    has_sub_program boolean DEFAULT false NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT part_processes_cycle_time_check CHECK ((cycle_time > 0)),
    CONSTRAINT part_processes_loading_time_check CHECK ((loading_time >= 0)),
    CONSTRAINT part_processes_production_time_check CHECK ((production_time >= 0)),
    CONSTRAINT part_processes_setup_time_check CHECK ((setup_time >= 0))
);


ALTER TABLE public.part_processes OWNER TO postgres;

--
-- Name: part_processes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.part_processes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.part_processes_id_seq OWNER TO postgres;

--
-- Name: part_processes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.part_processes_id_seq OWNED BY public.part_processes.id;


--
-- Name: part_sub_programs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.part_sub_programs (
    id integer NOT NULL,
    process_id integer NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    name character varying(200) NOT NULL,
    cycle_time integer DEFAULT 0 NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT part_sub_programs_cycle_time_check CHECK ((cycle_time >= 0))
);


ALTER TABLE public.part_sub_programs OWNER TO postgres;

--
-- Name: part_sub_programs_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.part_sub_programs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.part_sub_programs_id_seq OWNER TO postgres;

--
-- Name: part_sub_programs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.part_sub_programs_id_seq OWNED BY public.part_sub_programs.id;


--
-- Name: parts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.parts (
    id integer NOT NULL,
    user_id integer NOT NULL,
    clientele_id integer,
    part_no character varying(100) NOT NULL,
    part_name character varying(200) NOT NULL,
    part_count integer DEFAULT 1 NOT NULL,
    production_time integer DEFAULT 0 NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT parts_part_count_check CHECK ((part_count > 0)),
    CONSTRAINT parts_production_time_check CHECK ((production_time >= 0))
);


ALTER TABLE public.parts OWNER TO postgres;

--
-- Name: parts_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.parts_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.parts_id_seq OWNER TO postgres;

--
-- Name: parts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.parts_id_seq OWNED BY public.parts.id;


--
-- Name: production_schedule_items; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.production_schedule_items (
    id integer NOT NULL,
    schedule_id integer NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    schedule_date date NOT NULL,
    job_id character varying(50) NOT NULL,
    supervisor_id integer NOT NULL,
    operator_id integer NOT NULL,
    shift_id integer NOT NULL,
    part_id integer NOT NULL,
    process_id integer NOT NULL,
    quantity integer NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    total_minutes integer DEFAULT 0 NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT production_schedule_items_check CHECK ((end_time <> start_time)),
    CONSTRAINT production_schedule_items_quantity_check CHECK ((quantity > 0)),
    CONSTRAINT production_schedule_items_total_minutes_check CHECK ((total_minutes >= 0))
);


ALTER TABLE public.production_schedule_items OWNER TO postgres;

--
-- Name: production_schedule_items_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.production_schedule_items_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.production_schedule_items_id_seq OWNER TO postgres;

--
-- Name: production_schedule_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.production_schedule_items_id_seq OWNED BY public.production_schedule_items.id;


--
-- Name: production_schedules; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.production_schedules (
    id integer NOT NULL,
    user_id integer NOT NULL,
    machine_id integer NOT NULL,
    schedule_type character varying(10) NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT production_schedules_check CHECK ((end_date >= start_date)),
    CONSTRAINT production_schedules_schedule_type_check CHECK (((schedule_type)::text = ANY (ARRAY[('single'::character varying)::text, ('multiple'::character varying)::text])))
);


ALTER TABLE public.production_schedules OWNER TO postgres;

--
-- Name: production_schedules_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.production_schedules_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.production_schedules_id_seq OWNER TO postgres;

--
-- Name: production_schedules_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.production_schedules_id_seq OWNED BY public.production_schedules.id;


--
-- Name: products; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.products (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    code character varying(50),
    category_id integer,
    image character varying(255) DEFAULT 'no_image_available.png'::character varying,
    description text,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.products OWNER TO postgres;

--
-- Name: products_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.products_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.products_id_seq OWNER TO postgres;

--
-- Name: products_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.products_id_seq OWNED BY public.products.id;


--
-- Name: roles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.roles (
    id integer NOT NULL,
    name character varying(50) NOT NULL,
    description text,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.roles OWNER TO postgres;

--
-- Name: roles_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.roles_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.roles_id_seq OWNER TO postgres;

--
-- Name: roles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.roles_id_seq OWNED BY public.roles.id;


--
-- Name: shifts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.shifts (
    id integer NOT NULL,
    user_id integer NOT NULL,
    name character varying(100) NOT NULL,
    shift_type character varying(10) NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    working_days integer[] DEFAULT '{1,2,3,4,5,6,7}'::integer[] NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT shifts_check CHECK ((end_time <> start_time)),
    CONSTRAINT shifts_shift_type_check CHECK (((shift_type)::text = ANY (ARRAY[('day'::character varying)::text, ('night'::character varying)::text])))
);


ALTER TABLE public.shifts OWNER TO postgres;

--
-- Name: shifts_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.shifts_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.shifts_id_seq OWNER TO postgres;

--
-- Name: shifts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.shifts_id_seq OWNED BY public.shifts.id;


--
-- Name: states; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.states (
    id integer NOT NULL,
    country_id integer,
    name character varying(100) NOT NULL,
    code character varying(10),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.states OWNER TO postgres;

--
-- Name: states_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.states_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.states_id_seq OWNER TO postgres;

--
-- Name: states_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.states_id_seq OWNED BY public.states.id;


--
-- Name: user_cell_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_cell_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_cell_id_seq OWNER TO postgres;

--
-- Name: user_cell_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_cell_id_seq OWNED BY public.user_cell.id;


--
-- Name: user_city_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_city_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_city_id_seq OWNER TO postgres;

--
-- Name: user_city_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_city_id_seq OWNED BY public.user_city.id;


--
-- Name: user_country_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_country_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_country_id_seq OWNER TO postgres;

--
-- Name: user_country_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_country_id_seq OWNED BY public.user_country.id;


--
-- Name: user_filters; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_filters (
    id integer NOT NULL,
    user_id integer NOT NULL,
    filter_name character varying(30) NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.user_filters OWNER TO postgres;

--
-- Name: user_filters_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_filters_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_filters_id_seq OWNER TO postgres;

--
-- Name: user_filters_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_filters_id_seq OWNED BY public.user_filters.id;


--
-- Name: user_line_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_line_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_line_id_seq OWNER TO postgres;

--
-- Name: user_line_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_line_id_seq OWNED BY public.user_line.id;


--
-- Name: user_location_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_location_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_location_id_seq OWNER TO postgres;

--
-- Name: user_location_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_location_id_seq OWNED BY public.user_location.id;


--
-- Name: user_machine_access; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_machine_access (
    id integer NOT NULL,
    user_id integer NOT NULL,
    machine_id integer NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.user_machine_access OWNER TO postgres;

--
-- Name: user_machine_access_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_machine_access_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_machine_access_id_seq OWNER TO postgres;

--
-- Name: user_machine_access_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_machine_access_id_seq OWNED BY public.user_machine_access.id;


--
-- Name: user_machine_filters; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_machine_filters (
    id integer NOT NULL,
    user_id integer NOT NULL,
    user_country_id integer,
    user_state_id integer,
    user_city_id integer,
    branch_id integer,
    user_location_id integer,
    user_shop_id integer,
    user_line_id integer,
    all_machines boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.user_machine_filters OWNER TO postgres;

--
-- Name: user_machine_filters_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_machine_filters_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_machine_filters_id_seq OWNER TO postgres;

--
-- Name: user_machine_filters_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_machine_filters_id_seq OWNED BY public.user_machine_filters.id;


--
-- Name: user_machines; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_machines (
    id integer NOT NULL,
    user_id integer,
    machine_id integer NOT NULL,
    assigned_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone
);


ALTER TABLE public.user_machines OWNER TO postgres;

--
-- Name: user_machines_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_machines_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_machines_id_seq OWNER TO postgres;

--
-- Name: user_machines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_machines_id_seq OWNED BY public.user_machines.id;


--
-- Name: user_profiles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_profiles (
    id integer NOT NULL,
    user_id integer,
    designation character varying(100),
    grade character varying(50),
    birth_date date,
    joining_date date,
    blood_group character varying(5),
    profile_picture character varying(255),
    contact_person character varying(100),
    contact_phone character varying(20),
    theme character varying(20) DEFAULT 'dark_version'::character varying,
    timezone character varying(50) DEFAULT 'Asia/Kolkata'::character varying,
    language character varying(10) DEFAULT 'en'::character varying,
    start_day_time time without time zone,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    filters text[] DEFAULT '{}'::text[]
);


ALTER TABLE public.user_profiles OWNER TO postgres;

--
-- Name: user_profiles_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_profiles_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_profiles_id_seq OWNER TO postgres;

--
-- Name: user_profiles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_profiles_id_seq OWNED BY public.user_profiles.id;


--
-- Name: user_shop_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_shop_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_shop_id_seq OWNER TO postgres;

--
-- Name: user_shop_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_shop_id_seq OWNED BY public.user_shop.id;


--
-- Name: user_state_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_state_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_state_id_seq OWNER TO postgres;

--
-- Name: user_state_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_state_id_seq OWNED BY public.user_state.id;


--
-- Name: user_supervisor_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_supervisor_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_supervisor_id_seq OWNER TO postgres;

--
-- Name: user_supervisor_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_supervisor_id_seq OWNED BY public.user_supervisor.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.users (
    id integer NOT NULL,
    username character varying(50) NOT NULL,
    email character varying(255) NOT NULL,
    password character varying(255) NOT NULL,
    first_name character varying(100),
    last_name character varying(100),
    mobile character varying(20),
    role_id integer NOT NULL,
    branch_id integer,
    company_id integer,
    status character varying(20) DEFAULT 'active'::character varying,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.users OWNER TO postgres;

--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.users_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.users_id_seq OWNER TO postgres;

--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: addresses id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.addresses ALTER COLUMN id SET DEFAULT nextval('public.addresses_id_seq'::regclass);


--
-- Name: auth_tokens id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.auth_tokens ALTER COLUMN id SET DEFAULT nextval('public.auth_tokens_id_seq'::regclass);


--
-- Name: branches id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.branches ALTER COLUMN id SET DEFAULT nextval('public.branches_id_seq'::regclass);


--
-- Name: brands id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.brands ALTER COLUMN id SET DEFAULT nextval('public.brands_id_seq'::regclass);


--
-- Name: breaks id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.breaks ALTER COLUMN id SET DEFAULT nextval('public.breaks_id_seq'::regclass);


--
-- Name: categories id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categories ALTER COLUMN id SET DEFAULT nextval('public.categories_id_seq'::regclass);


--
-- Name: category_machines id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.category_machines ALTER COLUMN id SET DEFAULT nextval('public.category_machines_id_seq'::regclass);


--
-- Name: clienteles id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clienteles ALTER COLUMN id SET DEFAULT nextval('public.clienteles_id_seq'::regclass);


--
-- Name: cnc_variable_addresses id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cnc_variable_addresses ALTER COLUMN id SET DEFAULT nextval('public.cnc_variable_addresses_id_seq'::regclass);


--
-- Name: company_profiles id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.company_profiles ALTER COLUMN id SET DEFAULT nextval('public.company_profiles_id_seq'::regclass);


--
-- Name: controller_products id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.controller_products ALTER COLUMN id SET DEFAULT nextval('public.controller_products_id_seq'::regclass);


--
-- Name: controllers id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.controllers ALTER COLUMN id SET DEFAULT nextval('public.controllers_id_seq'::regclass);


--
-- Name: countries id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.countries ALTER COLUMN id SET DEFAULT nextval('public.countries_id_seq'::regclass);


--
-- Name: downtime_reasons id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.downtime_reasons ALTER COLUMN id SET DEFAULT nextval('public.downtime_reasons_id_seq'::regclass);


--
-- Name: holidays id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.holidays ALTER COLUMN id SET DEFAULT nextval('public.holidays_id_seq'::regclass);


--
-- Name: idle_reasons id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.idle_reasons ALTER COLUMN id SET DEFAULT nextval('public.idle_reasons_id_seq'::regclass);


--
-- Name: licence_keys id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.licence_keys ALTER COLUMN id SET DEFAULT nextval('public.licence_keys_id_seq'::regclass);


--
-- Name: machine_accuracies id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_accuracies ALTER COLUMN id SET DEFAULT nextval('public.machine_accuracies_id_seq'::regclass);


--
-- Name: machine_cycles id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_cycles ALTER COLUMN id SET DEFAULT nextval('public.machine_cycles_id_seq'::regclass);


--
-- Name: machine_events id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_events ALTER COLUMN id SET DEFAULT nextval('public.machine_events_id_seq'::regclass);


--
-- Name: machine_mode_log id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_mode_log ALTER COLUMN id SET DEFAULT nextval('public.machine_mode_log_id_seq'::regclass);


--
-- Name: machine_mode_reasons id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_mode_reasons ALTER COLUMN id SET DEFAULT nextval('public.machine_mode_reasons_id_seq'::regclass);


--
-- Name: machines id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines ALTER COLUMN id SET DEFAULT nextval('public.machines_id_seq'::regclass);


--
-- Name: maintenance_tasks id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.maintenance_tasks ALTER COLUMN id SET DEFAULT nextval('public.maintenance_tasks_id_seq'::regclass);


--
-- Name: models id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.models ALTER COLUMN id SET DEFAULT nextval('public.models_id_seq'::regclass);


--
-- Name: operator_tasks id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.operator_tasks ALTER COLUMN id SET DEFAULT nextval('public.operator_tasks_id_seq'::regclass);


--
-- Name: part_process_machines id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.part_process_machines ALTER COLUMN id SET DEFAULT nextval('public.part_process_machines_id_seq'::regclass);


--
-- Name: part_processes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.part_processes ALTER COLUMN id SET DEFAULT nextval('public.part_processes_id_seq'::regclass);


--
-- Name: part_sub_programs id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.part_sub_programs ALTER COLUMN id SET DEFAULT nextval('public.part_sub_programs_id_seq'::regclass);


--
-- Name: parts id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.parts ALTER COLUMN id SET DEFAULT nextval('public.parts_id_seq'::regclass);


--
-- Name: production_schedule_items id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.production_schedule_items ALTER COLUMN id SET DEFAULT nextval('public.production_schedule_items_id_seq'::regclass);


--
-- Name: production_schedules id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.production_schedules ALTER COLUMN id SET DEFAULT nextval('public.production_schedules_id_seq'::regclass);


--
-- Name: products id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.products ALTER COLUMN id SET DEFAULT nextval('public.products_id_seq'::regclass);


--
-- Name: roles id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles ALTER COLUMN id SET DEFAULT nextval('public.roles_id_seq'::regclass);


--
-- Name: shifts id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.shifts ALTER COLUMN id SET DEFAULT nextval('public.shifts_id_seq'::regclass);


--
-- Name: states id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.states ALTER COLUMN id SET DEFAULT nextval('public.states_id_seq'::regclass);


--
-- Name: user_cell id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_cell ALTER COLUMN id SET DEFAULT nextval('public.user_cell_id_seq'::regclass);


--
-- Name: user_city id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_city ALTER COLUMN id SET DEFAULT nextval('public.user_city_id_seq'::regclass);


--
-- Name: user_country id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_country ALTER COLUMN id SET DEFAULT nextval('public.user_country_id_seq'::regclass);


--
-- Name: user_filters id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_filters ALTER COLUMN id SET DEFAULT nextval('public.user_filters_id_seq'::regclass);


--
-- Name: user_line id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_line ALTER COLUMN id SET DEFAULT nextval('public.user_line_id_seq'::regclass);


--
-- Name: user_location id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_location ALTER COLUMN id SET DEFAULT nextval('public.user_location_id_seq'::regclass);


--
-- Name: user_machine_access id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_access ALTER COLUMN id SET DEFAULT nextval('public.user_machine_access_id_seq'::regclass);


--
-- Name: user_machine_filters id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_filters ALTER COLUMN id SET DEFAULT nextval('public.user_machine_filters_id_seq'::regclass);


--
-- Name: user_machines id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machines ALTER COLUMN id SET DEFAULT nextval('public.user_machines_id_seq'::regclass);


--
-- Name: user_profiles id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_profiles ALTER COLUMN id SET DEFAULT nextval('public.user_profiles_id_seq'::regclass);


--
-- Name: user_shop id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_shop ALTER COLUMN id SET DEFAULT nextval('public.user_shop_id_seq'::regclass);


--
-- Name: user_state id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_state ALTER COLUMN id SET DEFAULT nextval('public.user_state_id_seq'::regclass);


--
-- Name: user_supervisor id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_supervisor ALTER COLUMN id SET DEFAULT nextval('public.user_supervisor_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Data for Name: hypertable; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.hypertable (id, schema_name, table_name, associated_schema_name, associated_table_prefix, num_dimensions, chunk_sizing_func_schema, chunk_sizing_func_name, chunk_target_size, compression_state, compressed_hypertable_id, status) FROM stdin;
4	public	machine_telementry	_timescaledb_internal	_hyper_4	1	_timescaledb_functions	calculate_chunk_interval	0	0	\N	0
\.


--
-- Data for Name: bgw_job; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.bgw_job (id, application_name, schedule_interval, max_runtime, max_retries, retry_period, proc_schema, proc_name, owner, scheduled, fixed_schedule, initial_start, hypertable_id, config, check_schema, check_name, timezone) FROM stdin;
\.


--
-- Data for Name: chunk; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.chunk (id, relid, hypertable_id, status, osm_chunk, creation_time) FROM stdin;
\.


--
-- Data for Name: chunk_column_stats; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.chunk_column_stats (id, hypertable_id, chunk_id, column_name, range_start, range_end, valid) FROM stdin;
\.


--
-- Data for Name: compression_chunk_size; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.compression_chunk_size (chunk_id, compressed_chunk_id, uncompressed_heap_size, uncompressed_toast_size, uncompressed_index_size, compressed_heap_size, compressed_toast_size, compressed_index_size, numrows_pre_compression, numrows_post_compression, numrows_frozen_immediately) FROM stdin;
\.


--
-- Data for Name: compression_settings; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.compression_settings (relid, compress_relid, segmentby, orderby, orderby_desc, orderby_nullsfirst, index) FROM stdin;
\.


--
-- Data for Name: continuous_agg; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.continuous_agg (mat_hypertable_id, raw_hypertable_id, parent_mat_hypertable_id, user_view_schema, user_view_name, partial_view_schema, partial_view_name, direct_view_schema, direct_view_name, materialized_only, schema_change_timestamp, granular_refresh_enabled) FROM stdin;
\.


--
-- Data for Name: continuous_aggs_bucket_function; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.continuous_aggs_bucket_function (mat_hypertable_id, bucket_func, bucket_width, bucket_origin, bucket_offset, bucket_timezone, bucket_fixed_width) FROM stdin;
\.


--
-- Data for Name: continuous_aggs_hypertable_invalidation_log; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.continuous_aggs_hypertable_invalidation_log (hypertable_id, lowest_modified_value, greatest_modified_value, seqnum) FROM stdin;
\.


--
-- Data for Name: continuous_aggs_invalidation_threshold; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.continuous_aggs_invalidation_threshold (hypertable_id, watermark) FROM stdin;
\.


--
-- Data for Name: continuous_aggs_jobs_refresh_ranges; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.continuous_aggs_jobs_refresh_ranges (materialization_id, start_range, end_range, pid, job_id, created_at) FROM stdin;
\.


--
-- Data for Name: continuous_aggs_materialization_invalidation_log; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.continuous_aggs_materialization_invalidation_log (materialization_id, lowest_modified_value, greatest_modified_value, seqnum) FROM stdin;
\.


--
-- Data for Name: continuous_aggs_materialization_ranges; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.continuous_aggs_materialization_ranges (materialization_id, lowest_modified_value, greatest_modified_value) FROM stdin;
\.


--
-- Data for Name: continuous_aggs_tenant_tracking; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.continuous_aggs_tenant_tracking (hypertable_id, tenant_id, min_timestamp, max_timestamp, seqnum) FROM stdin;
\.


--
-- Data for Name: continuous_aggs_watermark; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.continuous_aggs_watermark (mat_hypertable_id, watermark) FROM stdin;
\.


--
-- Data for Name: dimension; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.dimension (id, hypertable_id, column_name, column_type, aligned, num_slices, partitioning_func_schema, partitioning_func, interval_length, compress_interval_length, integer_now_func_schema, integer_now_func) FROM stdin;
4	4	recorded_at	timestamp with time zone	t	\N	\N	\N	86400000000	\N	\N	\N
\.


--
-- Data for Name: dimension_slice; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.dimension_slice (id, chunk_id, dimension_id, range_start, range_end) FROM stdin;
\.


--
-- Data for Name: hypertable_cagg_settings; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.hypertable_cagg_settings (hypertable_id, granular_refresh_column, granular_refresh_start_offset, granular_refresh_end_offset) FROM stdin;
\.


--
-- Data for Name: metadata; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.metadata (key, value, include_in_telemetry) FROM stdin;
install_timestamp	2026-10-23 13:00:21.952905+05:30	t
timescaledb_version	2.30.1	f
exported_uuid	8b227459-00f3-4bd7-8c6b-56e3f584d9d4	t
\.


--
-- Data for Name: tablespace; Type: TABLE DATA; Schema: _timescaledb_catalog; Owner: postgres
--

COPY _timescaledb_catalog.tablespace (id, hypertable_id, tablespace_name) FROM stdin;
\.


--
-- Data for Name: addresses; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.addresses (id, user_id, address_type, address_line1, address_line2, city, pin_code, contact_person, contact_phone, is_default, is_deleted, deleted_at, created_at, updated_at, country_name, state_name) FROM stdin;
\.


--
-- Data for Name: auth_tokens; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.auth_tokens (id, user_id, token, token_type, device_type, device_info, expires_at, last_used_at, created_at, is_deleted, deleted_at, impersonated_by, status, ip_address, revoked_at, revoked_by, revoke_reason) FROM stdin;
\.


--
-- Data for Name: branches; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.branches (id, code, name, email, address, customer_id, gst_number, pan_number, status, is_deleted, deleted_at, created_at, updated_at, user_city_id) FROM stdin;
\.


--
-- Data for Name: brands; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.brands (id, name, code, description, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
185	Brand 847312702	\N	\N	t	2026-10-14 12:07:08.563248+05:30	2026-10-14 12:07:08.474976	2026-10-14 12:07:08.563248
1	Test Brand 138251500 Updated	TC138251500	\N	t	2026-10-12 17:48:44.146918+05:30	2026-10-12 17:48:44.139025	2026-10-12 17:48:44.146918
49	Test Brand 53606100 Updated	TC53606100	\N	t	2026-10-13 15:14:27.086272+05:30	2026-10-13 15:14:27.054052	2026-10-13 15:14:27.086272
4	Test Brand 138251500 Updated	TC138251500	\N	t	2026-10-12 17:48:44.148185+05:30	2026-10-12 17:48:44.147868	2026-10-12 17:48:44.148185
111	Test Brand 74514501 Updated	TC74514501	\N	t	2026-10-14 09:37:20.843512+05:30	2026-10-14 09:37:20.747079	2026-10-14 09:37:20.843512
5	Test Brand Ref 162588400	\N	\N	t	2026-10-12 17:48:44.17353+05:30	2026-10-12 17:48:44.162812	2026-10-12 17:48:44.17353
52	Test Brand 53606100 Updated	TC53606100	\N	t	2026-10-13 15:14:27.087929+05:30	2026-10-13 15:14:27.087522	2026-10-13 15:14:27.087929
6	Test Brand Ref 174094300	\N	\N	t	2026-10-12 17:48:44.175785+05:30	2026-10-12 17:48:44.174538	2026-10-12 17:48:44.175785
53	Test Brand Ref 117393500	\N	\N	t	2026-10-13 15:14:27.143826+05:30	2026-10-13 15:14:27.117505	2026-10-13 15:14:27.143826
114	Test Brand 74514501 Updated	TC74514501	\N	t	2026-10-14 09:37:20.846709+05:30	2026-10-14 09:37:20.846154	2026-10-14 09:37:20.846709
54	Test Brand Ref 144523800	\N	\N	t	2026-10-13 15:14:27.146367+05:30	2026-10-13 15:14:27.144928	2026-10-13 15:14:27.146367
7	Test Brand 672113800 Updated	TC672113800	\N	t	2026-10-12 17:48:50.679916+05:30	2026-10-12 17:48:50.672868	2026-10-12 17:48:50.679916
10	Test Brand 672113800 Updated	TC672113800	\N	t	2026-10-12 17:48:50.681956+05:30	2026-10-12 17:48:50.681304	2026-10-12 17:48:50.681956
115	Test Brand Ref 84711802	\N	\N	t	2026-10-14 09:37:20.888587+05:30	2026-10-14 09:37:20.847422	2026-10-14 09:37:20.888587
11	Test Brand Ref 697801600	\N	\N	t	2026-10-12 17:48:50.711368+05:30	2026-10-12 17:48:50.698191	2026-10-12 17:48:50.711368
12	Test Brand Ref 712340000	\N	\N	t	2026-10-12 17:48:50.714369+05:30	2026-10-12 17:48:50.712745	2026-10-12 17:48:50.714369
55	Test Brand 728818800 Updated	TC728818800	\N	t	2026-10-13 15:48:34.754092+05:30	2026-10-13 15:48:34.729436	2026-10-13 15:48:34.754092
117	Test Brand Ref 89089307	\N	\N	t	2026-10-14 09:37:20.8949+05:30	2026-10-14 09:37:20.891376	2026-10-14 09:37:20.8949
58	Test Brand 728818800 Updated	TC728818800	\N	t	2026-10-13 15:48:34.755478+05:30	2026-10-13 15:48:34.755149	2026-10-13 15:48:34.755478
13	Test Brand 261232500 Updated	TC261232500	\N	t	2026-10-12 17:48:53.272033+05:30	2026-10-12 17:48:53.261771	2026-10-12 17:48:53.272033
116	Test Brand Ref 88938906	\N	\N	t	2026-10-14 09:37:20.895828+05:30	2026-10-14 09:37:20.89004	2026-10-14 09:37:20.895828
16	Test Brand 261232500 Updated	TC261232500	\N	t	2026-10-12 17:48:53.273392+05:30	2026-10-12 17:48:53.273057	2026-10-12 17:48:53.273392
59	Test Brand Ref 782521100	\N	\N	t	2026-10-13 15:48:34.803249+05:30	2026-10-13 15:48:34.782612	2026-10-13 15:48:34.803249
17	Test Brand Ref 285218700	\N	\N	t	2026-10-12 17:48:53.296425+05:30	2026-10-12 17:48:53.285774	2026-10-12 17:48:53.296425
18	Test Brand Ref 297068900	\N	\N	t	2026-10-12 17:48:53.298916+05:30	2026-10-12 17:48:53.297581	2026-10-12 17:48:53.298916
60	Test Brand Ref 804018600	\N	\N	t	2026-10-13 15:48:34.805781+05:30	2026-10-13 15:48:34.804335	2026-10-13 15:48:34.805781
118	Test Brand Ref 89657208	\N	\N	t	2026-10-14 09:37:20.898784+05:30	2026-10-14 09:37:20.896709	2026-10-14 09:37:20.898784
62	Other brand 394910600	\N	\N	t	2026-10-13 16:26:29.514863+05:30	2026-10-13 16:26:29.406804	2026-10-13 16:26:29.514863
19	Test Brand 906849900 Updated	TC906849900	\N	t	2026-10-12 17:48:55.914131+05:30	2026-10-12 17:48:55.907655	2026-10-12 17:48:55.914131
61	Brand 394910600	\N	\N	t	2026-10-13 16:26:29.51529+05:30	2026-10-13 16:26:29.40501	2026-10-13 16:26:29.51529
22	Test Brand 906849900 Updated	TC906849900	\N	t	2026-10-12 17:48:55.915584+05:30	2026-10-12 17:48:55.915222	2026-10-12 17:48:55.915584
119	Test Brand Ref 90113811	\N	\N	t	2026-10-14 09:37:20.919213+05:30	2026-10-14 09:37:20.901408	2026-10-14 09:37:20.919213
23	Test Brand Ref 928165900	\N	\N	t	2026-10-12 17:48:55.938048+05:30	2026-10-12 17:48:55.928399	2026-10-12 17:48:55.938048
24	Test Brand Ref 939142900	\N	\N	t	2026-10-12 17:48:55.942397+05:30	2026-10-12 17:48:55.939378	2026-10-12 17:48:55.942397
63	Fanuc	\N	\N	f	\N	2026-10-13 17:51:53.39891	2026-10-13 17:51:53.39891
25	Test Brand 601793700 Updated	TC601793700	\N	t	2026-10-13 11:20:45.610841+05:30	2026-10-13 11:20:45.602418	2026-10-13 11:20:45.610841
64	Siemens	\N	\N	f	\N	2026-10-13 17:51:53.39891	2026-10-13 17:51:53.39891
28	Test Brand 601793700 Updated	TC601793700	\N	t	2026-10-13 11:20:45.613197+05:30	2026-10-13 11:20:45.612789	2026-10-13 11:20:45.613197
65	Heidenhain	\N	\N	f	\N	2026-10-13 17:51:53.39891	2026-10-13 17:51:53.39891
29	Test Brand Ref 626772900	\N	\N	t	2026-10-13 11:20:45.637674+05:30	2026-10-13 11:20:45.627099	2026-10-13 11:20:45.637674
66	Mitsubishi	\N	\N	f	\N	2026-10-13 17:51:53.39891	2026-10-13 17:51:53.39891
30	Test Brand Ref 638294600	\N	\N	t	2026-10-13 11:20:45.640009+05:30	2026-10-13 11:20:45.638794	2026-10-13 11:20:45.640009
31	Test Brand 605661400 Updated	TC605661400	\N	t	2026-10-13 13:25:36.616594+05:30	2026-10-13 13:25:36.606453	2026-10-13 13:25:36.616594
67	Test Brand 206659600 Updated	TC206659600	\N	t	2026-10-13 18:00:14.21509+05:30	2026-10-13 18:00:14.207455	2026-10-13 18:00:14.21509
34	Test Brand 605661400 Updated	TC605661400	\N	t	2026-10-13 13:25:36.619665+05:30	2026-10-13 13:25:36.619122	2026-10-13 13:25:36.619665
35	Test Brand Ref 636772500	\N	\N	t	2026-10-13 13:25:36.648981+05:30	2026-10-13 13:25:36.636994	2026-10-13 13:25:36.648981
70	Test Brand 206659600 Updated	TC206659600	\N	t	2026-10-13 18:00:14.21665+05:30	2026-10-13 18:00:14.216184	2026-10-13 18:00:14.21665
36	Test Brand Ref 650172700	\N	\N	t	2026-10-13 13:25:36.652559+05:30	2026-10-13 13:25:36.650626	2026-10-13 13:25:36.652559
71	Test Brand Ref 239722300	\N	\N	t	2026-10-13 18:00:14.269001+05:30	2026-10-13 18:00:14.240057	2026-10-13 18:00:14.269001
37	Test Brand 302674900 Updated	TC302674900	\N	t	2026-10-13 13:25:45.309436+05:30	2026-10-13 13:25:45.303508	2026-10-13 13:25:45.309436
73	Test Brand Ref 270968700	\N	\N	t	2026-10-13 18:00:14.273825+05:30	2026-10-13 18:00:14.271305	2026-10-13 18:00:14.273825
40	Test Brand 302674900 Updated	TC302674900	\N	t	2026-10-13 13:25:45.310569+05:30	2026-10-13 13:25:45.31028	2026-10-13 13:25:45.310569
72	Test Brand Ref 269419000	\N	\N	t	2026-10-13 18:00:14.274751+05:30	2026-10-13 18:00:14.269931	2026-10-13 18:00:14.274751
41	Test Brand Ref 321222900	\N	\N	t	2026-10-13 13:25:45.330205+05:30	2026-10-13 13:25:45.32171	2026-10-13 13:25:45.330205
42	Test Brand Ref 330976600	\N	\N	t	2026-10-13 13:25:45.332265+05:30	2026-10-13 13:25:45.331161	2026-10-13 13:25:45.332265
74	Test Brand Ref 274932800	\N	\N	t	2026-10-13 18:00:14.277192+05:30	2026-10-13 18:00:14.2753	2026-10-13 18:00:14.277192
75	Test Brand Ref 278468100	\N	\N	t	2026-10-13 18:00:14.291796+05:30	2026-10-13 18:00:14.278619	2026-10-13 18:00:14.291796
43	Test Brand 61015300 Updated	TC61015300	\N	t	2026-10-13 14:57:56.069073+05:30	2026-10-13 14:57:56.061807	2026-10-13 14:57:56.069073
46	Test Brand 61015300 Updated	TC61015300	\N	t	2026-10-13 14:57:56.071041+05:30	2026-10-13 14:57:56.070513	2026-10-13 14:57:56.071041
76	Test Brand Ref 291690900	\N	\N	t	2026-10-13 18:00:14.293075+05:30	2026-10-13 18:00:14.292264	2026-10-13 18:00:14.293075
47	Test Brand Ref 87293500	\N	\N	t	2026-10-13 14:57:56.101766+05:30	2026-10-13 14:57:56.087818	2026-10-13 14:57:56.101766
48	Test Brand Ref 102595300	\N	\N	t	2026-10-13 14:57:56.1046+05:30	2026-10-13 14:57:56.102909	2026-10-13 14:57:56.1046
78	Test Brand 562404002 Updated	TC562404002	\N	t	2026-10-13 18:01:25.632977+05:30	2026-10-13 18:01:25.625011	2026-10-13 18:01:25.632977
81	Test Brand 562404002 Updated	TC562404002	\N	t	2026-10-13 18:01:25.634959+05:30	2026-10-13 18:01:25.634479	2026-10-13 18:01:25.634959
82	Test Brand Ref 564871308	\N	\N	t	2026-10-13 18:01:25.671071+05:30	2026-10-13 18:01:25.649146	2026-10-13 18:01:25.671071
84	Test Brand Ref 567262513	\N	\N	t	2026-10-13 18:01:25.675639+05:30	2026-10-13 18:01:25.673196	2026-10-13 18:01:25.675639
83	Test Brand Ref 567153212	\N	\N	t	2026-10-13 18:01:25.676565+05:30	2026-10-13 18:01:25.671969	2026-10-13 18:01:25.676565
85	Test Brand Ref 567663914	\N	\N	t	2026-10-13 18:01:25.679855+05:30	2026-10-13 18:01:25.67719	2026-10-13 18:01:25.679855
86	Test Brand Ref 568127917	\N	\N	t	2026-10-13 18:01:25.697407+05:30	2026-10-13 18:01:25.68182	2026-10-13 18:01:25.697407
88	Test Brand Ref 569834520	\N	\N	t	2026-10-13 18:01:25.717201+05:30	2026-10-13 18:01:25.698442	2026-10-13 18:01:25.717201
87	Test Brand Ref 569781219	\N	\N	t	2026-10-13 18:01:25.717667+05:30	2026-10-13 18:01:25.697967	2026-10-13 18:01:25.717667
89	Test Brand 966478102 Updated	TC966478102	\N	t	2026-10-13 18:01:39.672678+05:30	2026-10-13 18:01:39.665576	2026-10-13 18:01:39.672678
92	Test Brand 966478102 Updated	TC966478102	\N	t	2026-10-13 18:01:39.67429+05:30	2026-10-13 18:01:39.673863	2026-10-13 18:01:39.67429
93	Test Brand Ref 968643908	\N	\N	t	2026-10-13 18:01:39.708872+05:30	2026-10-13 18:01:39.686964	2026-10-13 18:01:39.708872
95	Test Brand Ref 971057213	\N	\N	t	2026-10-13 18:01:39.713207+05:30	2026-10-13 18:01:39.711027	2026-10-13 18:01:39.713207
94	Test Brand Ref 970954612	\N	\N	t	2026-10-13 18:01:39.714107+05:30	2026-10-13 18:01:39.709759	2026-10-13 18:01:39.714107
96	Test Brand Ref 971524614	\N	\N	t	2026-10-13 18:01:39.717498+05:30	2026-10-13 18:01:39.715568	2026-10-13 18:01:39.717498
97	Test Brand Ref 971846917	\N	\N	t	2026-10-13 18:01:39.732039+05:30	2026-10-13 18:01:39.718815	2026-10-13 18:01:39.732039
99	Test Brand Ref 973238120	\N	\N	t	2026-10-13 18:01:39.740587+05:30	2026-10-13 18:01:39.732895	2026-10-13 18:01:39.740587
98	Test Brand Ref 973238119	\N	\N	t	2026-10-13 18:01:39.740871+05:30	2026-10-13 18:01:39.732545	2026-10-13 18:01:39.740871
100	Test Brand 715317003 Updated	TC715317003	\N	t	2026-10-13 18:01:47.160797+05:30	2026-10-13 18:01:47.153763	2026-10-13 18:01:47.160797
103	Test Brand 715317003 Updated	TC715317003	\N	t	2026-10-13 18:01:47.162176+05:30	2026-10-13 18:01:47.161786	2026-10-13 18:01:47.162176
104	Test Brand Ref 717503409	\N	\N	t	2026-10-13 18:01:47.19759+05:30	2026-10-13 18:01:47.175648	2026-10-13 18:01:47.19759
106	Test Brand Ref 719956514	\N	\N	t	2026-10-13 18:01:47.202312+05:30	2026-10-13 18:01:47.199833	2026-10-13 18:01:47.202312
105	Test Brand Ref 719798313	\N	\N	t	2026-10-13 18:01:47.203337+05:30	2026-10-13 18:01:47.198537	2026-10-13 18:01:47.203337
107	Test Brand Ref 720315415	\N	\N	t	2026-10-13 18:01:47.206431+05:30	2026-10-13 18:01:47.203885	2026-10-13 18:01:47.206431
108	Test Brand Ref 720784618	\N	\N	t	2026-10-13 18:01:47.225215+05:30	2026-10-13 18:01:47.208362	2026-10-13 18:01:47.225215
110	Test Brand Ref 722616921	\N	\N	t	2026-10-13 18:01:47.235157+05:30	2026-10-13 18:01:47.226578	2026-10-13 18:01:47.235157
109	Test Brand Ref 722564620	\N	\N	t	2026-10-13 18:01:47.235436+05:30	2026-10-13 18:01:47.225999	2026-10-13 18:01:47.235436
186	Other brand 847312702	\N	\N	t	2026-10-14 12:07:08.56291+05:30	2026-10-14 12:07:08.476141	2026-10-14 12:07:08.56291
121	Test Brand Ref 91962114	\N	\N	t	2026-10-14 09:37:20.933767+05:30	2026-10-14 09:37:20.920152	2026-10-14 09:37:20.933767
120	Test Brand Ref 91962113	\N	\N	t	2026-10-14 09:37:20.934129+05:30	2026-10-14 09:37:20.919729	2026-10-14 09:37:20.934129
123	Other brand 93421215	\N	\N	t	2026-10-14 09:37:21.072829+05:30	2026-10-14 09:37:20.949927	2026-10-14 09:37:21.072829
122	Brand 93421215	\N	\N	t	2026-10-14 09:37:21.079633+05:30	2026-10-14 09:37:20.949576	2026-10-14 09:37:21.079633
124	Test Brand Ref 166674301	\N	\N	t	2026-10-14 09:37:31.714734+05:30	2026-10-14 09:37:31.668126	2026-10-14 09:37:31.714734
190	Other brand B857087506	\N	\N	t	2026-10-14 12:07:08.863264+05:30	2026-10-14 12:07:08.585953	2026-10-14 12:07:08.863264
126	Test Brand Ref 171984406	\N	\N	t	2026-10-14 09:37:31.726038+05:30	2026-10-14 09:37:31.720251	2026-10-14 09:37:31.726038
125	Test Brand Ref 171828505	\N	\N	t	2026-10-14 09:37:31.729525+05:30	2026-10-14 09:37:31.718781	2026-10-14 09:37:31.729525
189	Brand B857087506	\N	\N	t	2026-10-14 12:07:08.863537+05:30	2026-10-14 12:07:08.585739	2026-10-14 12:07:08.863537
127	Test Brand Ref 172990307	\N	\N	t	2026-10-14 09:37:31.737941+05:30	2026-10-14 09:37:31.730498	2026-10-14 09:37:31.737941
188	Other brand A857087506	\N	\N	t	2026-10-14 12:07:08.868157+05:30	2026-10-14 12:07:08.572855	2026-10-14 12:07:08.868157
128	Test Brand Ref 173831310	\N	\N	t	2026-10-14 09:37:31.766685+05:30	2026-10-14 09:37:31.738761	2026-10-14 09:37:31.766685
187	Brand A857087506	\N	\N	t	2026-10-14 12:07:08.868423+05:30	2026-10-14 12:07:08.572605	2026-10-14 12:07:08.868423
129	Test Brand 815311403 Updated	TC815311403	\N	t	2026-10-14 09:37:38.231717+05:30	2026-10-14 09:37:38.157867	2026-10-14 09:37:38.231717
132	Test Brand 815311403 Updated	TC815311403	\N	t	2026-10-14 09:37:38.294645+05:30	2026-10-14 09:37:38.283384	2026-10-14 09:37:38.294645
191	Test Brand 884581003 Updated	TC884581003	\N	t	2026-10-14 12:41:48.865379+05:30	2026-10-14 12:41:48.846381	2026-10-14 12:41:48.865379
133	Test Brand Ref 848741109	\N	\N	t	2026-10-14 09:37:38.609449+05:30	2026-10-14 09:37:38.488209	2026-10-14 09:37:38.609449
194	Test Brand 884581003 Updated	TC884581003	\N	t	2026-10-14 12:41:48.866698+05:30	2026-10-14 12:41:48.866347	2026-10-14 12:41:48.866698
135	Test Brand Ref 861533014	\N	\N	t	2026-10-14 09:37:39.998409+05:30	2026-10-14 09:37:38.61554	2026-10-14 09:37:39.998409
134	Test Brand Ref 861068913	\N	\N	t	2026-10-14 09:37:41.355936+05:30	2026-10-14 09:37:38.611027	2026-10-14 09:37:41.355936
136	Test Brand Ref 253905115	\N	\N	t	2026-10-14 09:37:46.49702+05:30	2026-10-14 09:37:42.539611	2026-10-14 09:37:46.49702
195	Test Brand Ref 889583909	\N	\N	t	2026-10-14 12:41:48.937882+05:30	2026-10-14 12:41:48.895998	2026-10-14 12:41:48.937882
137	Test Brand Ref 721624618	\N	\N	t	2026-10-14 09:37:51.49057+05:30	2026-10-14 09:37:47.217351	2026-10-14 09:37:51.49057
139	Test Brand Ref 168632821	\N	\N	t	2026-10-14 09:37:52.245191+05:30	2026-10-14 09:37:51.686638	2026-10-14 09:37:52.245191
138	Test Brand Ref 155984520	\N	\N	t	2026-10-14 09:37:52.262182+05:30	2026-10-14 09:37:51.560221	2026-10-14 09:37:52.262182
197	Test Brand Ref 893991614	\N	\N	t	2026-10-14 12:41:48.94328+05:30	2026-10-14 12:41:48.940267	2026-10-14 12:41:48.94328
196	Test Brand Ref 893835413	\N	\N	t	2026-10-14 12:41:48.944875+05:30	2026-10-14 12:41:48.938813	2026-10-14 12:41:48.944875
141	Other brand 229469522	\N	\N	t	2026-10-14 09:37:53.969355+05:30	2026-10-14 09:37:52.371637	2026-10-14 09:37:53.969355
140	Brand 229469522	\N	\N	t	2026-10-14 09:37:53.998175+05:30	2026-10-14 09:37:52.340279	2026-10-14 09:37:53.998175
198	Test Brand Ref 894557615	\N	\N	t	2026-10-14 12:41:48.948303+05:30	2026-10-14 12:41:48.945961	2026-10-14 12:41:48.948303
199	Test Brand Ref 894911518	\N	\N	t	2026-10-14 12:41:48.979018+05:30	2026-10-14 12:41:48.949642	2026-10-14 12:41:48.979018
142	Test Brand 621898603 Updated	TC621898603	\N	t	2026-10-14 09:38:36.226351+05:30	2026-10-14 09:38:36.219783	2026-10-14 09:38:36.226351
145	Test Brand 621898603 Updated	TC621898603	\N	t	2026-10-14 09:38:36.227665+05:30	2026-10-14 09:38:36.227343	2026-10-14 09:38:36.227665
146	Test Brand Ref 624292409	\N	\N	t	2026-10-14 09:38:36.273387+05:30	2026-10-14 09:38:36.2435	2026-10-14 09:38:36.273387
201	Test Brand Ref 897993821	\N	\N	t	2026-10-14 12:41:48.992687+05:30	2026-10-14 12:41:48.980009	2026-10-14 12:41:48.992687
200	Test Brand Ref 897943020	\N	\N	t	2026-10-14 12:41:48.993006+05:30	2026-10-14 12:41:48.979574	2026-10-14 12:41:48.993006
148	Test Brand Ref 627498114	\N	\N	t	2026-10-14 09:38:36.279363+05:30	2026-10-14 09:38:36.275468	2026-10-14 09:38:36.279363
147	Test Brand Ref 627375513	\N	\N	t	2026-10-14 09:38:36.28134+05:30	2026-10-14 09:38:36.274234	2026-10-14 09:38:36.28134
149	Test Brand Ref 628177915	\N	\N	t	2026-10-14 09:38:36.284409+05:30	2026-10-14 09:38:36.282092	2026-10-14 09:38:36.284409
150	Test Brand Ref 628534618	\N	\N	t	2026-10-14 09:38:36.301725+05:30	2026-10-14 09:38:36.285596	2026-10-14 09:38:36.301725
203	Other brand 899315822	\N	\N	t	2026-10-14 12:41:49.095518+05:30	2026-10-14 12:41:48.995288	2026-10-14 12:41:49.095518
202	Brand 899315822	\N	\N	t	2026-10-14 12:41:49.095801+05:30	2026-10-14 12:41:48.995009	2026-10-14 12:41:49.095801
152	Test Brand Ref 630237621	\N	\N	t	2026-10-14 09:38:36.314335+05:30	2026-10-14 09:38:36.302688	2026-10-14 09:38:36.314335
151	Test Brand Ref 630186520	\N	\N	t	2026-10-14 09:38:36.314625+05:30	2026-10-14 09:38:36.30227	2026-10-14 09:38:36.314625
154	Other brand 631445522	\N	\N	t	2026-10-14 09:38:36.386788+05:30	2026-10-14 09:38:36.316678	2026-10-14 09:38:36.386788
153	Brand 631445522	\N	\N	t	2026-10-14 09:38:36.387111+05:30	2026-10-14 09:38:36.316404	2026-10-14 09:38:36.387111
207	Other brand B911479328	\N	\N	t	2026-10-14 12:41:49.447665+05:30	2026-10-14 12:41:49.138209	2026-10-14 12:41:49.447665
206	Brand B911479328	\N	\N	t	2026-10-14 12:41:49.447953+05:30	2026-10-14 12:41:49.137488	2026-10-14 12:41:49.447953
155	Test Brand 622003 Updated	TC622003	\N	t	2026-10-14 11:57:30.026823+05:30	2026-10-14 11:57:30.008617	2026-10-14 11:57:30.026823
205	Other brand A911479328	\N	\N	t	2026-10-14 12:41:49.453949+05:30	2026-10-14 12:41:49.116831	2026-10-14 12:41:49.453949
158	Test Brand 622003 Updated	TC622003	\N	t	2026-10-14 11:57:30.028251+05:30	2026-10-14 11:57:30.027869	2026-10-14 11:57:30.028251
204	Brand A911479328	\N	\N	t	2026-10-14 12:41:49.454296+05:30	2026-10-14 12:41:49.116564	2026-10-14 12:41:49.454296
159	Test Brand Ref 5399309	\N	\N	t	2026-10-14 11:57:30.085625+05:30	2026-10-14 11:57:30.054518	2026-10-14 11:57:30.085625
161	Test Brand Ref 8736014	\N	\N	t	2026-10-14 11:57:30.091446+05:30	2026-10-14 11:57:30.087942	2026-10-14 11:57:30.091446
160	Test Brand Ref 8623713	\N	\N	t	2026-10-14 11:57:30.092173+05:30	2026-10-14 11:57:30.086464	2026-10-14 11:57:30.092173
162	Test Brand Ref 9228215	\N	\N	t	2026-10-14 11:57:30.09454+05:30	2026-10-14 11:57:30.09265	2026-10-14 11:57:30.09454
163	Test Brand Ref 9539818	\N	\N	t	2026-10-14 11:57:30.120749+05:30	2026-10-14 11:57:30.095788	2026-10-14 11:57:30.120749
211	Other brand 3279490019	\N	\N	t	2026-10-14 12:55:13.597173+05:30	2026-10-14 12:55:13.490421	2026-10-14 12:55:13.597173
210	Brand 3279490019	\N	\N	t	2026-10-14 12:55:13.597811+05:30	2026-10-14 12:55:13.489945	2026-10-14 12:55:13.597811
165	Test Brand Ref 12153221	\N	\N	t	2026-10-14 11:57:30.132854+05:30	2026-10-14 11:57:30.12163	2026-10-14 11:57:30.132854
164	Test Brand Ref 12098820	\N	\N	t	2026-10-14 11:57:30.133169+05:30	2026-10-14 11:57:30.121205	2026-10-14 11:57:30.133169
209	Other brand 327949001	\N	\N	t	2026-10-14 12:55:13.602917+05:30	2026-10-14 12:55:13.31296	2026-10-14 12:55:13.602917
208	Brand 327949001	\N	\N	t	2026-10-14 12:55:13.603201+05:30	2026-10-14 12:55:13.299833	2026-10-14 12:55:13.603201
167	Other brand 13336822	\N	\N	t	2026-10-14 11:57:30.218055+05:30	2026-10-14 11:57:30.135549	2026-10-14 11:57:30.218055
166	Brand 13336822	\N	\N	t	2026-10-14 11:57:30.218435+05:30	2026-10-14 11:57:30.135234	2026-10-14 11:57:30.218435
212	Test Brand Ref 765262502	\N	\N	t	2026-10-14 12:55:27.695979+05:30	2026-10-14 12:55:27.654634	2026-10-14 12:55:27.695979
168	Test Brand 56441303 Updated	TC56441303	\N	t	2026-10-14 12:07:00.584121+05:30	2026-10-14 12:07:00.565733	2026-10-14 12:07:00.584121
214	Other brand 769633603	\N	\N	t	2026-10-14 12:55:27.778007+05:30	2026-10-14 12:55:27.701941	2026-10-14 12:55:27.778007
171	Test Brand 56441303 Updated	TC56441303	\N	t	2026-10-14 12:07:00.586556+05:30	2026-10-14 12:07:00.585686	2026-10-14 12:07:00.586556
213	Brand 769633603	\N	\N	t	2026-10-14 12:55:27.778276+05:30	2026-10-14 12:55:27.701237	2026-10-14 12:55:27.778276
172	Test Brand Ref 61743809	\N	\N	t	2026-10-14 12:07:00.662703+05:30	2026-10-14 12:07:00.617571	2026-10-14 12:07:00.662703
174	Test Brand Ref 66465114	\N	\N	t	2026-10-14 12:07:00.669501+05:30	2026-10-14 12:07:00.665163	2026-10-14 12:07:00.669501
173	Test Brand Ref 66307213	\N	\N	t	2026-10-14 12:07:00.670772+05:30	2026-10-14 12:07:00.663613	2026-10-14 12:07:00.670772
175	Test Brand Ref 67107715	\N	\N	t	2026-10-14 12:07:00.676172+05:30	2026-10-14 12:07:00.67145	2026-10-14 12:07:00.676172
176	Test Brand Ref 68091318	\N	\N	t	2026-10-14 12:07:00.71697+05:30	2026-10-14 12:07:00.681381	2026-10-14 12:07:00.71697
218	Other brand 7779789049	\N	\N	t	2026-10-14 12:55:27.835563+05:30	2026-10-14 12:55:27.796356	2026-10-14 12:55:27.835563
217	Brand 7779789049	\N	\N	t	2026-10-14 12:55:27.835815+05:30	2026-10-14 12:55:27.796121	2026-10-14 12:55:27.835815
178	Test Brand Ref 71863721	\N	\N	t	2026-10-14 12:07:00.73347+05:30	2026-10-14 12:07:00.719037	2026-10-14 12:07:00.73347
177	Test Brand Ref 71813420	\N	\N	t	2026-10-14 12:07:00.73385+05:30	2026-10-14 12:07:00.718457	2026-10-14 12:07:00.73385
216	Other brand 777978904	\N	\N	t	2026-10-14 12:55:27.839465+05:30	2026-10-14 12:55:27.781467	2026-10-14 12:55:27.839465
215	Brand 777978904	\N	\N	t	2026-10-14 12:55:27.839718+05:30	2026-10-14 12:55:27.781238	2026-10-14 12:55:27.839718
180	Other brand 73394922	\N	\N	t	2026-10-14 12:07:00.818882+05:30	2026-10-14 12:07:00.736077	2026-10-14 12:07:00.818882
179	Brand 73394922	\N	\N	t	2026-10-14 12:07:00.819186+05:30	2026-10-14 12:07:00.735801	2026-10-14 12:07:00.819186
184	Other brand B83246528	\N	\N	t	2026-10-14 12:07:01.145904+05:30	2026-10-14 12:07:00.851683	2026-10-14 12:07:01.145904
183	Brand B83246528	\N	\N	t	2026-10-14 12:07:01.146179+05:30	2026-10-14 12:07:00.851458	2026-10-14 12:07:01.146179
182	Other brand A83246528	\N	\N	t	2026-10-14 12:07:01.151508+05:30	2026-10-14 12:07:00.834168	2026-10-14 12:07:01.151508
181	Brand A83246528	\N	\N	t	2026-10-14 12:07:01.151876+05:30	2026-10-14 12:07:00.83393	2026-10-14 12:07:01.151876
222	Other brand 161897019	\N	\N	t	2026-10-14 15:27:40.361055+05:30	2026-10-14 15:27:40.271994	2026-10-14 15:27:40.361055
221	Brand 161897019	\N	\N	t	2026-10-14 15:27:40.361453+05:30	2026-10-14 15:27:40.271691	2026-10-14 15:27:40.361453
220	Other brand 16189701	\N	\N	t	2026-10-14 15:27:40.36686+05:30	2026-10-14 15:27:40.19897	2026-10-14 15:27:40.36686
219	Brand 16189701	\N	\N	t	2026-10-14 15:27:40.36733+05:30	2026-10-14 15:27:40.185945	2026-10-14 15:27:40.36733
223	Test Brand Ref 36865503	\N	\N	t	2026-10-14 15:27:40.400373+05:30	2026-10-14 15:27:40.370242	2026-10-14 15:27:40.400373
224	Brand 40066304	\N	\N	t	2026-10-14 15:27:40.470048+05:30	2026-10-14 15:27:40.402742	2026-10-14 15:27:40.470048
225	Other brand 40066304	\N	\N	t	2026-10-14 15:27:40.469777+05:30	2026-10-14 15:27:40.408606	2026-10-14 15:27:40.469777
285	Other brand 5216632019	\N	\N	t	2026-10-14 16:26:15.713072+05:30	2026-10-14 16:26:15.580656	2026-10-14 16:26:15.713072
284	Brand 5216632019	\N	\N	t	2026-10-14 16:26:15.713553+05:30	2026-10-14 16:26:15.580022	2026-10-14 16:26:15.713553
283	Other brand 521663201	\N	\N	t	2026-10-14 16:26:15.720005+05:30	2026-10-14 16:26:15.289943	2026-10-14 16:26:15.720005
229	Other brand 471232059	\N	\N	t	2026-10-14 15:27:40.543418+05:30	2026-10-14 15:27:40.485331	2026-10-14 15:27:40.543418
228	Brand 471232059	\N	\N	t	2026-10-14 15:27:40.543738+05:30	2026-10-14 15:27:40.48509	2026-10-14 15:27:40.543738
227	Other brand 47123205	\N	\N	t	2026-10-14 15:27:40.547969+05:30	2026-10-14 15:27:40.47388	2026-10-14 15:27:40.547969
226	Brand 47123205	\N	\N	t	2026-10-14 15:27:40.548222+05:30	2026-10-14 15:27:40.47363	2026-10-14 15:27:40.548222
282	Brand 521663201	\N	\N	t	2026-10-14 16:26:15.720301+05:30	2026-10-14 16:26:15.270989	2026-10-14 16:26:15.720301
393	Test Brand 523882603 Updated	TC523882603	\N	t	2026-10-15 12:46:25.246111+05:30	2026-10-15 12:46:25.23945	2026-10-15 12:46:25.246111
287	Other brand 572189502	\N	\N	t	2026-10-14 16:26:15.773962+05:30	2026-10-14 16:26:15.724019	2026-10-14 16:26:15.773962
286	Brand 572189502	\N	\N	t	2026-10-14 16:26:15.774273+05:30	2026-10-14 16:26:15.723764	2026-10-14 16:26:15.774273
396	Test Brand 523882603 Updated	TC523882603	\N	t	2026-10-15 12:46:25.247478+05:30	2026-10-15 12:46:25.247119	2026-10-15 12:46:25.247478
397	Test Brand Ref 526473209	\N	\N	t	2026-10-15 12:46:25.296307+05:30	2026-10-15 12:46:25.264883	2026-10-15 12:46:25.296307
291	Other brand 5775058039	\N	\N	t	2026-10-14 16:26:15.817496+05:30	2026-10-14 16:26:15.788054	2026-10-14 16:26:15.817496
290	Brand 5775058039	\N	\N	t	2026-10-14 16:26:15.817724+05:30	2026-10-14 16:26:15.787756	2026-10-14 16:26:15.817724
289	Other brand 577505803	\N	\N	t	2026-10-14 16:26:15.820723+05:30	2026-10-14 16:26:15.777482	2026-10-14 16:26:15.820723
288	Brand 577505803	\N	\N	t	2026-10-14 16:26:15.820914+05:30	2026-10-14 16:26:15.777166	2026-10-14 16:26:15.820914
399	Test Brand Ref 529954914	\N	\N	t	2026-10-15 12:46:25.304166+05:30	2026-10-15 12:46:25.300324	2026-10-15 12:46:25.304166
398	Test Brand Ref 529707313	\N	\N	t	2026-10-15 12:46:25.305486+05:30	2026-10-15 12:46:25.297537	2026-10-15 12:46:25.305486
317	Test Brand 562131803 Updated	TC562131803	\N	t	2026-10-15 12:22:15.643133+05:30	2026-10-15 12:22:15.621788	2026-10-15 12:22:15.643133
320	Test Brand 562131803 Updated	TC562131803	\N	t	2026-10-15 12:22:15.644963+05:30	2026-10-15 12:22:15.644386	2026-10-15 12:22:15.644963
400	Test Brand Ref 530590315	\N	\N	t	2026-10-15 12:46:25.311275+05:30	2026-10-15 12:46:25.30615	2026-10-15 12:46:25.311275
321	Test Brand Ref 569462309	\N	\N	t	2026-10-15 12:22:15.733244+05:30	2026-10-15 12:22:15.695187	2026-10-15 12:22:15.733244
323	Test Brand Ref 573542814	\N	\N	t	2026-10-15 12:22:15.737993+05:30	2026-10-15 12:22:15.735666	2026-10-15 12:22:15.737993
322	Test Brand Ref 573385413	\N	\N	t	2026-10-15 12:22:15.738999+05:30	2026-10-15 12:22:15.734319	2026-10-15 12:22:15.738999
324	Test Brand Ref 573968715	\N	\N	t	2026-10-15 12:22:15.742026+05:30	2026-10-15 12:22:15.739925	2026-10-15 12:22:15.742026
404	Other brand 5312311179	\N	\N	t	2026-10-15 12:46:25.439189+05:30	2026-10-15 12:46:25.362906	2026-10-15 12:46:25.439189
403	Brand 5312311179	\N	\N	t	2026-10-15 12:46:25.439557+05:30	2026-10-15 12:46:25.362514	2026-10-15 12:46:25.439557
402	Other brand 531231117	\N	\N	t	2026-10-15 12:46:25.444418+05:30	2026-10-15 12:46:25.314692	2026-10-15 12:46:25.444418
328	Other brand 5742727179	\N	\N	t	2026-10-15 12:22:15.90123+05:30	2026-10-15 12:22:15.823566	2026-10-15 12:22:15.90123
327	Brand 5742727179	\N	\N	t	2026-10-15 12:22:15.901496+05:30	2026-10-15 12:22:15.821988	2026-10-15 12:22:15.901496
326	Other brand 574272717	\N	\N	t	2026-10-15 12:22:15.905332+05:30	2026-10-15 12:22:15.746239	2026-10-15 12:22:15.905332
325	Brand 574272717	\N	\N	t	2026-10-15 12:22:15.905572+05:30	2026-10-15 12:22:15.745841	2026-10-15 12:22:15.905572
401	Brand 531231117	\N	\N	t	2026-10-15 12:46:25.444868+05:30	2026-10-15 12:46:25.314358	2026-10-15 12:46:25.444868
329	Test Brand Ref 592472620	\N	\N	t	2026-10-15 12:22:15.938272+05:30	2026-10-15 12:22:15.925462	2026-10-15 12:22:15.938272
405	Test Brand Ref 546648520	\N	\N	t	2026-10-15 12:46:25.485396+05:30	2026-10-15 12:46:25.466893	2026-10-15 12:46:25.485396
331	Test Brand Ref 593848323	\N	\N	t	2026-10-15 12:22:15.946971+05:30	2026-10-15 12:22:15.938995	2026-10-15 12:22:15.946971
330	Test Brand Ref 593848322	\N	\N	t	2026-10-15 12:22:15.947246+05:30	2026-10-15 12:22:15.938684	2026-10-15 12:22:15.947246
333	Other brand 594722624	\N	\N	t	2026-10-15 12:22:15.995872+05:30	2026-10-15 12:22:15.949465	2026-10-15 12:22:15.995872
332	Brand 594722624	\N	\N	t	2026-10-15 12:22:15.996236+05:30	2026-10-15 12:22:15.949162	2026-10-15 12:22:15.996236
407	Test Brand Ref 548910723	\N	\N	t	2026-10-15 12:46:25.499824+05:30	2026-10-15 12:46:25.489673	2026-10-15 12:46:25.499824
406	Test Brand Ref 548705822	\N	\N	t	2026-10-15 12:46:25.500136+05:30	2026-10-15 12:46:25.488997	2026-10-15 12:46:25.500136
337	Other brand 6005302279	\N	\N	t	2026-10-15 12:22:16.065225+05:30	2026-10-15 12:22:16.017769	2026-10-15 12:22:16.065225
336	Brand 6005302279	\N	\N	t	2026-10-15 12:22:16.065536+05:30	2026-10-15 12:22:16.017461	2026-10-15 12:22:16.065536
335	Other brand 600530227	\N	\N	t	2026-10-15 12:22:16.070547+05:30	2026-10-15 12:22:16.007537	2026-10-15 12:22:16.070547
334	Brand 600530227	\N	\N	t	2026-10-15 12:22:16.070785+05:30	2026-10-15 12:22:16.007191	2026-10-15 12:22:16.070785
409	Other brand 550013024	\N	\N	t	2026-10-15 12:46:25.547969+05:30	2026-10-15 12:46:25.502065	2026-10-15 12:46:25.547969
408	Brand 550013024	\N	\N	t	2026-10-15 12:46:25.548367+05:30	2026-10-15 12:46:25.501774	2026-10-15 12:46:25.548367
341	Other brand B613948633	\N	\N	t	2026-10-15 12:22:16.456825+05:30	2026-10-15 12:22:16.149796	2026-10-15 12:22:16.456825
340	Brand B613948633	\N	\N	t	2026-10-15 12:22:16.457065+05:30	2026-10-15 12:22:16.149527	2026-10-15 12:22:16.457065
339	Other brand A613948633	\N	\N	t	2026-10-15 12:22:16.461029+05:30	2026-10-15 12:22:16.141566	2026-10-15 12:22:16.461029
338	Brand A613948633	\N	\N	t	2026-10-15 12:22:16.461234+05:30	2026-10-15 12:22:16.14128	2026-10-15 12:22:16.461234
413	Other brand 5556877279	\N	\N	t	2026-10-15 12:46:25.603342+05:30	2026-10-15 12:46:25.570224	2026-10-15 12:46:25.603342
412	Brand 5556877279	\N	\N	t	2026-10-15 12:46:25.603547+05:30	2026-10-15 12:46:25.56995	2026-10-15 12:46:25.603547
370	Other brand 9339817019	\N	\N	t	2026-10-15 12:45:29.517467+05:30	2026-10-15 12:45:29.42649	2026-10-15 12:45:29.517467
369	Brand 9339817019	\N	\N	t	2026-10-15 12:45:29.517819+05:30	2026-10-15 12:45:29.425751	2026-10-15 12:45:29.517819
368	Other brand 933981701	\N	\N	t	2026-10-15 12:45:29.521604+05:30	2026-10-15 12:45:29.350738	2026-10-15 12:45:29.521604
367	Brand 933981701	\N	\N	t	2026-10-15 12:45:29.521846+05:30	2026-10-15 12:45:29.34787	2026-10-15 12:45:29.521846
411	Other brand 555687727	\N	\N	t	2026-10-15 12:46:25.606907+05:30	2026-10-15 12:46:25.558641	2026-10-15 12:46:25.606907
371	Test Brand Ref 953600104	\N	\N	t	2026-10-15 12:45:29.553565+05:30	2026-10-15 12:45:29.536621	2026-10-15 12:45:29.553565
410	Brand 555687727	\N	\N	t	2026-10-15 12:46:25.607166+05:30	2026-10-15 12:46:25.558347	2026-10-15 12:46:25.607166
373	Test Brand Ref 955432907	\N	\N	t	2026-10-15 12:45:29.56332+05:30	2026-10-15 12:45:29.554635	2026-10-15 12:45:29.56332
372	Test Brand Ref 955381306	\N	\N	t	2026-10-15 12:45:29.565039+05:30	2026-10-15 12:45:29.554179	2026-10-15 12:45:29.565039
375	Other brand 956490108	\N	\N	t	2026-10-15 12:45:29.612798+05:30	2026-10-15 12:45:29.567021	2026-10-15 12:45:29.612798
374	Brand 956490108	\N	\N	t	2026-10-15 12:45:29.613059+05:30	2026-10-15 12:45:29.566795	2026-10-15 12:45:29.613059
417	Other brand B568759833	\N	\N	t	2026-10-15 12:46:26.009086+05:30	2026-10-15 12:46:25.700705	2026-10-15 12:46:26.009086
416	Brand B568759833	\N	\N	t	2026-10-15 12:46:26.009402+05:30	2026-10-15 12:46:25.700456	2026-10-15 12:46:26.009402
415	Other brand A568759833	\N	\N	t	2026-10-15 12:46:26.013684+05:30	2026-10-15 12:46:25.689543	2026-10-15 12:46:26.013684
379	Other brand 9615119099	\N	\N	t	2026-10-15 12:45:29.656708+05:30	2026-10-15 12:45:29.62618	2026-10-15 12:45:29.656708
378	Brand 9615119099	\N	\N	t	2026-10-15 12:45:29.656933+05:30	2026-10-15 12:45:29.625893	2026-10-15 12:45:29.656933
377	Other brand 961511909	\N	\N	t	2026-10-15 12:45:29.660384+05:30	2026-10-15 12:45:29.616978	2026-10-15 12:45:29.660384
376	Brand 961511909	\N	\N	t	2026-10-15 12:45:29.660614+05:30	2026-10-15 12:45:29.61677	2026-10-15 12:45:29.660614
414	Brand A568759833	\N	\N	t	2026-10-15 12:46:26.013962+05:30	2026-10-15 12:46:25.689252	2026-10-15 12:46:26.013962
383	Other brand 9500979019	\N	\N	t	2026-10-15 12:45:39.635435+05:30	2026-10-15 12:45:39.549362	2026-10-15 12:45:39.635435
382	Brand 9500979019	\N	\N	t	2026-10-15 12:45:39.63585+05:30	2026-10-15 12:45:39.549014	2026-10-15 12:45:39.63585
381	Other brand 950097901	\N	\N	t	2026-10-15 12:45:39.641624+05:30	2026-10-15 12:45:39.509859	2026-10-15 12:45:39.641624
380	Brand 950097901	\N	\N	t	2026-10-15 12:45:39.641926+05:30	2026-10-15 12:45:39.508252	2026-10-15 12:45:39.641926
384	Test Brand Ref 965773004	\N	\N	t	2026-10-15 12:45:39.677159+05:30	2026-10-15 12:45:39.658234	2026-10-15 12:45:39.677159
421	Other brand 420500019	\N	\N	t	2026-10-15 14:46:20.748462+05:30	2026-10-15 14:46:20.648663	2026-10-15 14:46:20.748462
420	Brand 420500019	\N	\N	t	2026-10-15 14:46:20.748873+05:30	2026-10-15 14:46:20.648305	2026-10-15 14:46:20.748873
386	Test Brand Ref 967882907	\N	\N	t	2026-10-15 12:45:39.692013+05:30	2026-10-15 12:45:39.679041	2026-10-15 12:45:39.692013
385	Test Brand Ref 967780506	\N	\N	t	2026-10-15 12:45:39.692672+05:30	2026-10-15 12:45:39.678257	2026-10-15 12:45:39.692672
419	Other brand 42050001	\N	\N	t	2026-10-15 14:46:20.754479+05:30	2026-10-15 14:46:20.502907	2026-10-15 14:46:20.754479
418	Brand 42050001	\N	\N	t	2026-10-15 14:46:20.754761+05:30	2026-10-15 14:46:20.464116	2026-10-15 14:46:20.754761
388	Other brand 969307208	\N	\N	t	2026-10-15 12:45:39.749926+05:30	2026-10-15 12:45:39.695436	2026-10-15 12:45:39.749926
387	Brand 969307208	\N	\N	t	2026-10-15 12:45:39.750182+05:30	2026-10-15 12:45:39.695113	2026-10-15 12:45:39.750182
392	Other brand 9751276099	\N	\N	t	2026-10-15 12:45:39.803987+05:30	2026-10-15 12:45:39.763662	2026-10-15 12:45:39.803987
391	Brand 9751276099	\N	\N	t	2026-10-15 12:45:39.80419+05:30	2026-10-15 12:45:39.763456	2026-10-15 12:45:39.80419
390	Other brand 975127609	\N	\N	t	2026-10-15 12:45:39.807362+05:30	2026-10-15 12:45:39.753202	2026-10-15 12:45:39.807362
389	Brand 975127609	\N	\N	t	2026-10-15 12:45:39.807671+05:30	2026-10-15 12:45:39.753006	2026-10-15 12:45:39.807671
425	Other brand 756810027	\N	\N	t	2026-10-15 14:46:20.955784+05:30	2026-10-15 14:46:20.91692	2026-10-15 14:46:20.955784
424	Brand 756810027	\N	\N	t	2026-10-15 14:46:20.95779+05:30	2026-10-15 14:46:20.916141	2026-10-15 14:46:20.95779
423	Other brand 75681002	\N	\N	t	2026-10-15 14:46:20.969595+05:30	2026-10-15 14:46:20.759274	2026-10-15 14:46:20.969595
422	Brand 75681002	\N	\N	t	2026-10-15 14:46:20.969814+05:30	2026-10-15 14:46:20.758952	2026-10-15 14:46:20.969814
428	Brand 8082561019	\N	\N	t	2026-10-15 14:46:28.222971+05:30	2026-10-15 14:46:28.163024	2026-10-15 14:46:28.222971
427	Other brand 808256101	\N	\N	t	2026-10-15 14:46:28.227172+05:30	2026-10-15 14:46:28.093552	2026-10-15 14:46:28.227172
233	Other brand 1932926019	\N	\N	t	2026-10-14 15:28:02.06589+05:30	2026-10-14 15:28:01.994343	2026-10-14 15:28:02.06589
232	Brand 1932926019	\N	\N	t	2026-10-14 15:28:02.066217+05:30	2026-10-14 15:28:01.994044	2026-10-14 15:28:02.066217
231	Other brand 193292601	\N	\N	t	2026-10-14 15:28:02.070549+05:30	2026-10-14 15:28:01.942887	2026-10-14 15:28:02.070549
230	Brand 193292601	\N	\N	t	2026-10-14 15:28:02.070818+05:30	2026-10-14 15:28:01.941294	2026-10-14 15:28:02.070818
234	Test Brand Ref 207266003	\N	\N	t	2026-10-14 15:28:02.089731+05:30	2026-10-14 15:28:02.073098	2026-10-14 15:28:02.089731
292	Test Brand 754258003 Updated	TC754258003	\N	t	2026-10-15 10:20:47.562986+05:30	2026-10-15 10:20:47.543245	2026-10-15 10:20:47.562986
236	Other brand 209017604	\N	\N	t	2026-10-14 15:28:02.139642+05:30	2026-10-14 15:28:02.09202	2026-10-14 15:28:02.139642
235	Brand 209017604	\N	\N	t	2026-10-14 15:28:02.139916+05:30	2026-10-14 15:28:02.091791	2026-10-14 15:28:02.139916
295	Test Brand 754258003 Updated	TC754258003	\N	t	2026-10-15 10:20:47.564463+05:30	2026-10-15 10:20:47.564026	2026-10-15 10:20:47.564463
296	Test Brand Ref 759715909	\N	\N	t	2026-10-15 10:20:47.631582+05:30	2026-10-15 10:20:47.597329	2026-10-15 10:20:47.631582
240	Other brand 2140857059	\N	\N	t	2026-10-14 15:28:02.188332+05:30	2026-10-14 15:28:02.154491	2026-10-14 15:28:02.188332
239	Brand 2140857059	\N	\N	t	2026-10-14 15:28:02.188627+05:30	2026-10-14 15:28:02.154256	2026-10-14 15:28:02.188627
238	Other brand 214085705	\N	\N	t	2026-10-14 15:28:02.191905+05:30	2026-10-14 15:28:02.143232	2026-10-14 15:28:02.191905
237	Brand 214085705	\N	\N	t	2026-10-14 15:28:02.192099+05:30	2026-10-14 15:28:02.143005	2026-10-14 15:28:02.192099
298	Test Brand Ref 763315614	\N	\N	t	2026-10-15 10:20:47.635794+05:30	2026-10-15 10:20:47.633523	2026-10-15 10:20:47.635794
297	Test Brand Ref 763209413	\N	\N	t	2026-10-15 10:20:47.636698+05:30	2026-10-15 10:20:47.632447	2026-10-15 10:20:47.636698
244	Other brand 1589422019	\N	\N	t	2026-10-14 15:41:11.779356+05:30	2026-10-14 15:41:11.686997	2026-10-14 15:41:11.779356
243	Brand 1589422019	\N	\N	t	2026-10-14 15:41:11.779731+05:30	2026-10-14 15:41:11.686627	2026-10-14 15:41:11.779731
242	Other brand 158942201	\N	\N	t	2026-10-14 15:41:11.783656+05:30	2026-10-14 15:41:11.620247	2026-10-14 15:41:11.783656
241	Brand 158942201	\N	\N	t	2026-10-14 15:41:11.783886+05:30	2026-10-14 15:41:11.606853	2026-10-14 15:41:11.783886
299	Test Brand Ref 763684815	\N	\N	t	2026-10-15 10:20:47.639921+05:30	2026-10-15 10:20:47.637164	2026-10-15 10:20:47.639921
248	Other brand 1785631029	\N	\N	t	2026-10-14 15:41:11.83829+05:30	2026-10-14 15:41:11.804998	2026-10-14 15:41:11.83829
247	Brand 1785631029	\N	\N	t	2026-10-14 15:41:11.838593+05:30	2026-10-14 15:41:11.804696	2026-10-14 15:41:11.838593
246	Other brand 178563102	\N	\N	t	2026-10-14 15:41:11.84291+05:30	2026-10-14 15:41:11.787772	2026-10-14 15:41:11.84291
245	Brand 178563102	\N	\N	t	2026-10-14 15:41:11.843132+05:30	2026-10-14 15:41:11.787367	2026-10-14 15:41:11.843132
303	Other brand 7640435179	\N	\N	t	2026-10-15 10:20:47.785774+05:30	2026-10-15 10:20:47.686857	2026-10-15 10:20:47.785774
302	Brand 7640435179	\N	\N	t	2026-10-15 10:20:47.78614+05:30	2026-10-15 10:20:47.686532	2026-10-15 10:20:47.78614
301	Other brand 764043517	\N	\N	t	2026-10-15 10:20:47.790511+05:30	2026-10-15 10:20:47.642675	2026-10-15 10:20:47.790511
252	Other brand 5730982019	\N	\N	t	2026-10-14 15:51:05.986069+05:30	2026-10-14 15:51:05.834625	2026-10-14 15:51:05.986069
251	Brand 5730982019	\N	\N	t	2026-10-14 15:51:05.986886+05:30	2026-10-14 15:51:05.833777	2026-10-14 15:51:05.986886
250	Other brand 573098201	\N	\N	t	2026-10-14 15:51:05.996497+05:30	2026-10-14 15:51:05.782569	2026-10-14 15:51:05.996497
249	Brand 573098201	\N	\N	t	2026-10-14 15:51:05.996846+05:30	2026-10-14 15:51:05.740046	2026-10-14 15:51:05.996846
300	Brand 764043517	\N	\N	t	2026-10-15 10:20:47.790832+05:30	2026-10-15 10:20:47.64244	2026-10-15 10:20:47.790832
304	Test Brand Ref 779250819	\N	\N	t	2026-10-15 10:20:47.805744+05:30	2026-10-15 10:20:47.7931	2026-10-15 10:20:47.805744
256	Other brand 6003831029	\N	\N	t	2026-10-14 15:51:06.112418+05:30	2026-10-14 15:51:06.033718	2026-10-14 15:51:06.112418
255	Brand 6003831029	\N	\N	t	2026-10-14 15:51:06.112816+05:30	2026-10-14 15:51:06.033395	2026-10-14 15:51:06.112816
254	Other brand 600383102	\N	\N	t	2026-10-14 15:51:06.121717+05:30	2026-10-14 15:51:06.006347	2026-10-14 15:51:06.121717
253	Brand 600383102	\N	\N	t	2026-10-14 15:51:06.121971+05:30	2026-10-14 15:51:06.005669	2026-10-14 15:51:06.121971
306	Test Brand Ref 780626722	\N	\N	t	2026-10-15 10:20:47.814716+05:30	2026-10-15 10:20:47.806534	2026-10-15 10:20:47.814716
305	Test Brand Ref 780558821	\N	\N	t	2026-10-15 10:20:47.814978+05:30	2026-10-15 10:20:47.806165	2026-10-15 10:20:47.814978
257	Test Brand 832013803 Updated	TC832013803	\N	t	2026-10-14 16:09:28.328396+05:30	2026-10-14 16:09:28.320565	2026-10-14 16:09:28.328396
260	Test Brand 832013803 Updated	TC832013803	\N	t	2026-10-14 16:09:28.329724+05:30	2026-10-14 16:09:28.329363	2026-10-14 16:09:28.329724
308	Other brand 781488023	\N	\N	t	2026-10-15 10:20:47.860817+05:30	2026-10-15 10:20:47.816933	2026-10-15 10:20:47.860817
261	Test Brand Ref 835719509	\N	\N	t	2026-10-14 16:09:28.379696+05:30	2026-10-14 16:09:28.357328	2026-10-14 16:09:28.379696
307	Brand 781488023	\N	\N	t	2026-10-15 10:20:47.861116+05:30	2026-10-15 10:20:47.816663	2026-10-15 10:20:47.861116
263	Test Brand Ref 838115414	\N	\N	t	2026-10-14 16:09:28.383594+05:30	2026-10-14 16:09:28.381424	2026-10-14 16:09:28.383594
262	Test Brand Ref 838011713	\N	\N	t	2026-10-14 16:09:28.384497+05:30	2026-10-14 16:09:28.380454	2026-10-14 16:09:28.384497
264	Test Brand Ref 838469315	\N	\N	t	2026-10-14 16:09:28.386762+05:30	2026-10-14 16:09:28.384986	2026-10-14 16:09:28.386762
312	Other brand 7870395269	\N	\N	t	2026-10-15 10:20:47.927136+05:30	2026-10-15 10:20:47.883139	2026-10-15 10:20:47.927136
311	Brand 7870395269	\N	\N	t	2026-10-15 10:20:47.927463+05:30	2026-10-15 10:20:47.882808	2026-10-15 10:20:47.927463
268	Other brand 8387817179	\N	\N	t	2026-10-14 16:09:28.482642+05:30	2026-10-14 16:09:28.423827	2026-10-14 16:09:28.482642
267	Brand 8387817179	\N	\N	t	2026-10-14 16:09:28.482913+05:30	2026-10-14 16:09:28.423419	2026-10-14 16:09:28.482913
266	Other brand 838781717	\N	\N	t	2026-10-14 16:09:28.488364+05:30	2026-10-14 16:09:28.389743	2026-10-14 16:09:28.488364
265	Brand 838781717	\N	\N	t	2026-10-14 16:09:28.488632+05:30	2026-10-14 16:09:28.389512	2026-10-14 16:09:28.488632
310	Other brand 787039526	\N	\N	t	2026-10-15 10:20:47.931196+05:30	2026-10-15 10:20:47.872457	2026-10-15 10:20:47.931196
269	Test Brand Ref 849088319	\N	\N	t	2026-10-14 16:09:28.503365+05:30	2026-10-14 16:09:28.491202	2026-10-14 16:09:28.503365
309	Brand 787039526	\N	\N	t	2026-10-15 10:20:47.931471+05:30	2026-10-15 10:20:47.872157	2026-10-15 10:20:47.931471
271	Test Brand Ref 850367622	\N	\N	t	2026-10-14 16:09:28.513924+05:30	2026-10-14 16:09:28.504089	2026-10-14 16:09:28.513924
270	Test Brand Ref 850367621	\N	\N	t	2026-10-14 16:09:28.514808+05:30	2026-10-14 16:09:28.503769	2026-10-14 16:09:28.514808
273	Other brand 851444423	\N	\N	t	2026-10-14 16:09:28.560709+05:30	2026-10-14 16:09:28.518033	2026-10-14 16:09:28.560709
272	Brand 851444423	\N	\N	t	2026-10-14 16:09:28.561006+05:30	2026-10-14 16:09:28.517775	2026-10-14 16:09:28.561006
316	Other brand B801317832	\N	\N	t	2026-10-15 10:20:48.486073+05:30	2026-10-15 10:20:48.025031	2026-10-15 10:20:48.486073
315	Brand B801317832	\N	\N	t	2026-10-15 10:20:48.486343+05:30	2026-10-15 10:20:48.024764	2026-10-15 10:20:48.486343
314	Other brand A801317832	\N	\N	t	2026-10-15 10:20:48.490328+05:30	2026-10-15 10:20:48.014605	2026-10-15 10:20:48.490328
277	Other brand 8567715269	\N	\N	t	2026-10-14 16:09:28.618827+05:30	2026-10-14 16:09:28.584846	2026-10-14 16:09:28.618827
276	Brand 8567715269	\N	\N	t	2026-10-14 16:09:28.619073+05:30	2026-10-14 16:09:28.584576	2026-10-14 16:09:28.619073
275	Other brand 856771526	\N	\N	t	2026-10-14 16:09:28.622144+05:30	2026-10-14 16:09:28.570617	2026-10-14 16:09:28.622144
274	Brand 856771526	\N	\N	t	2026-10-14 16:09:28.622342+05:30	2026-10-14 16:09:28.570194	2026-10-14 16:09:28.622342
313	Brand A801317832	\N	\N	t	2026-10-15 10:20:48.49052+05:30	2026-10-15 10:20:48.014411	2026-10-15 10:20:48.49052
281	Other brand B868524232	\N	\N	t	2026-10-14 16:09:29.165824+05:30	2026-10-14 16:09:28.697143	2026-10-14 16:09:29.165824
280	Brand B868524232	\N	\N	t	2026-10-14 16:09:29.166133+05:30	2026-10-14 16:09:28.696886	2026-10-14 16:09:29.166133
279	Other brand A868524232	\N	\N	t	2026-10-14 16:09:29.170912+05:30	2026-10-14 16:09:28.686946	2026-10-14 16:09:29.170912
278	Brand A868524232	\N	\N	t	2026-10-14 16:09:29.171152+05:30	2026-10-14 16:09:28.686666	2026-10-14 16:09:29.171152
342	Test Brand 678325803 Updated	TC678325803	\N	t	2026-10-15 12:22:26.796829+05:30	2026-10-15 12:22:26.783639	2026-10-15 12:22:26.796829
345	Test Brand 678325803 Updated	TC678325803	\N	t	2026-10-15 12:22:26.798486+05:30	2026-10-15 12:22:26.798077	2026-10-15 12:22:26.798486
346	Test Brand Ref 681351409	\N	\N	t	2026-10-15 12:22:26.834633+05:30	2026-10-15 12:22:26.813683	2026-10-15 12:22:26.834633
348	Test Brand Ref 683640814	\N	\N	t	2026-10-15 12:22:26.838379+05:30	2026-10-15 12:22:26.836484	2026-10-15 12:22:26.838379
347	Test Brand Ref 683487913	\N	\N	t	2026-10-15 12:22:26.83928+05:30	2026-10-15 12:22:26.835402	2026-10-15 12:22:26.83928
349	Test Brand Ref 683950315	\N	\N	t	2026-10-15 12:22:26.8414+05:30	2026-10-15 12:22:26.839732	2026-10-15 12:22:26.8414
353	Other brand 6850317179	\N	\N	t	2026-10-15 12:22:26.944035+05:30	2026-10-15 12:22:26.878417	2026-10-15 12:22:26.944035
352	Brand 6850317179	\N	\N	t	2026-10-15 12:22:26.944311+05:30	2026-10-15 12:22:26.878178	2026-10-15 12:22:26.944311
351	Other brand 685031717	\N	\N	t	2026-10-15 12:22:26.970067+05:30	2026-10-15 12:22:26.853125	2026-10-15 12:22:26.970067
350	Brand 685031717	\N	\N	t	2026-10-15 12:22:26.97047+05:30	2026-10-15 12:22:26.852774	2026-10-15 12:22:26.97047
354	Test Brand Ref 700032120	\N	\N	t	2026-10-15 12:22:27.016667+05:30	2026-10-15 12:22:27.000978	2026-10-15 12:22:27.016667
356	Test Brand Ref 701716123	\N	\N	t	2026-10-15 12:22:27.026641+05:30	2026-10-15 12:22:27.017642	2026-10-15 12:22:27.026641
355	Test Brand Ref 701716122	\N	\N	t	2026-10-15 12:22:27.027031+05:30	2026-10-15 12:22:27.017278	2026-10-15 12:22:27.027031
358	Other brand 702718024	\N	\N	t	2026-10-15 12:22:27.082934+05:30	2026-10-15 12:22:27.029438	2026-10-15 12:22:27.082934
357	Brand 702718024	\N	\N	t	2026-10-15 12:22:27.083246+05:30	2026-10-15 12:22:27.029045	2026-10-15 12:22:27.083246
362	Other brand 7093317279	\N	\N	t	2026-10-15 12:22:27.17599+05:30	2026-10-15 12:22:27.120479	2026-10-15 12:22:27.17599
361	Brand 7093317279	\N	\N	t	2026-10-15 12:22:27.176281+05:30	2026-10-15 12:22:27.120167	2026-10-15 12:22:27.176281
360	Other brand 709331727	\N	\N	t	2026-10-15 12:22:27.188303+05:30	2026-10-15 12:22:27.095431	2026-10-15 12:22:27.188303
359	Brand 709331727	\N	\N	t	2026-10-15 12:22:27.188571+05:30	2026-10-15 12:22:27.095088	2026-10-15 12:22:27.188571
366	Other brand B725678733	\N	\N	t	2026-10-15 12:22:27.592853+05:30	2026-10-15 12:22:27.267965	2026-10-15 12:22:27.592853
365	Brand B725678733	\N	\N	t	2026-10-15 12:22:27.593294+05:30	2026-10-15 12:22:27.267663	2026-10-15 12:22:27.593294
364	Other brand A725678733	\N	\N	t	2026-10-15 12:22:27.61318+05:30	2026-10-15 12:22:27.258754	2026-10-15 12:22:27.61318
363	Brand A725678733	\N	\N	t	2026-10-15 12:22:27.613591+05:30	2026-10-15 12:22:27.258512	2026-10-15 12:22:27.613591
429	Other brand 8082561019	\N	\N	t	2026-10-15 14:46:28.221608+05:30	2026-10-15 14:46:28.164039	2026-10-15 14:46:28.221608
426	Brand 808256101	\N	\N	t	2026-10-15 14:46:28.227442+05:30	2026-10-15 14:46:28.091841	2026-10-15 14:46:28.227442
433	Other brand 8230418027	\N	\N	t	2026-10-15 14:46:28.30376+05:30	2026-10-15 14:46:28.294015	2026-10-15 14:46:28.30376
432	Brand 8230418027	\N	\N	t	2026-10-15 14:46:28.30406+05:30	2026-10-15 14:46:28.293782	2026-10-15 14:46:28.30406
431	Other brand 823041802	\N	\N	t	2026-10-15 14:46:28.311523+05:30	2026-10-15 14:46:28.232795	2026-10-15 14:46:28.311523
430	Brand 823041802	\N	\N	t	2026-10-15 14:46:28.311733+05:30	2026-10-15 14:46:28.232481	2026-10-15 14:46:28.311733
434	Test Brand 304874903 Updated	TC304874903	\N	t	2026-10-15 14:47:13.057859+05:30	2026-10-15 14:47:13.049822	2026-10-15 14:47:13.057859
437	Test Brand 304874903 Updated	TC304874903	\N	t	2026-10-15 14:47:13.05931+05:30	2026-10-15 14:47:13.058905	2026-10-15 14:47:13.05931
438	Test Brand Ref 307497109	\N	\N	t	2026-10-15 14:47:13.099428+05:30	2026-10-15 14:47:13.07523	2026-10-15 14:47:13.099428
440	Test Brand Ref 310133114	\N	\N	t	2026-10-15 14:47:13.104227+05:30	2026-10-15 14:47:13.10177	2026-10-15 14:47:13.104227
439	Test Brand Ref 309977913	\N	\N	t	2026-10-15 14:47:13.105227+05:30	2026-10-15 14:47:13.100315	2026-10-15 14:47:13.105227
441	Test Brand Ref 310562615	\N	\N	t	2026-10-15 14:47:13.108084+05:30	2026-10-15 14:47:13.105763	2026-10-15 14:47:13.108084
445	Other brand 3108998179	\N	\N	t	2026-10-15 14:47:13.215375+05:30	2026-10-15 14:47:13.147818	2026-10-15 14:47:13.215375
444	Brand 3108998179	\N	\N	t	2026-10-15 14:47:13.215637+05:30	2026-10-15 14:47:13.147446	2026-10-15 14:47:13.215637
443	Other brand 310899817	\N	\N	t	2026-10-15 14:47:13.219563+05:30	2026-10-15 14:47:13.111511	2026-10-15 14:47:13.219563
442	Brand 310899817	\N	\N	t	2026-10-15 14:47:13.219914+05:30	2026-10-15 14:47:13.11115	2026-10-15 14:47:13.219914
446	Test Brand Ref 323976620	\N	\N	t	2026-10-15 14:47:13.254851+05:30	2026-10-15 14:47:13.240019	2026-10-15 14:47:13.254851
448	Test Brand Ref 325541923	\N	\N	t	2026-10-15 14:47:13.263055+05:30	2026-10-15 14:47:13.255693	2026-10-15 14:47:13.263055
447	Test Brand Ref 325490922	\N	\N	t	2026-10-15 14:47:13.263286+05:30	2026-10-15 14:47:13.25531	2026-10-15 14:47:13.263286
450	Other brand 326315824	\N	\N	t	2026-10-15 14:47:13.308514+05:30	2026-10-15 14:47:13.265008	2026-10-15 14:47:13.308514
449	Brand 326315824	\N	\N	t	2026-10-15 14:47:13.308808+05:30	2026-10-15 14:47:13.2648	2026-10-15 14:47:13.308808
454	Other brand 3317444279	\N	\N	t	2026-10-15 14:47:13.359441+05:30	2026-10-15 14:47:13.329831	2026-10-15 14:47:13.359441
453	Brand 3317444279	\N	\N	t	2026-10-15 14:47:13.359641+05:30	2026-10-15 14:47:13.329575	2026-10-15 14:47:13.359641
452	Other brand 331744427	\N	\N	t	2026-10-15 14:47:13.3627+05:30	2026-10-15 14:47:13.319641	2026-10-15 14:47:13.3627
451	Brand 331744427	\N	\N	t	2026-10-15 14:47:13.362952+05:30	2026-10-15 14:47:13.31932	2026-10-15 14:47:13.362952
458	Other brand 3364423287	\N	\N	t	2026-10-15 14:47:13.430294+05:30	2026-10-15 14:47:13.421506	2026-10-15 14:47:13.430294
457	Brand 3364423287	\N	\N	t	2026-10-15 14:47:13.430492+05:30	2026-10-15 14:47:13.421222	2026-10-15 14:47:13.430492
456	Other brand 336442328	\N	\N	t	2026-10-15 14:47:13.437187+05:30	2026-10-15 14:47:13.366676	2026-10-15 14:47:13.437187
455	Brand 336442328	\N	\N	t	2026-10-15 14:47:13.437481+05:30	2026-10-15 14:47:13.366324	2026-10-15 14:47:13.437481
462	Other brand B349158634	\N	\N	t	2026-10-15 14:47:13.812564+05:30	2026-10-15 14:47:13.501768	2026-10-15 14:47:13.812564
461	Brand B349158634	\N	\N	t	2026-10-15 14:47:13.812836+05:30	2026-10-15 14:47:13.501572	2026-10-15 14:47:13.812836
460	Other brand A349158634	\N	\N	t	2026-10-15 14:47:13.817282+05:30	2026-10-15 14:47:13.49387	2026-10-15 14:47:13.817282
459	Brand A349158634	\N	\N	t	2026-10-15 14:47:13.817509+05:30	2026-10-15 14:47:13.493631	2026-10-15 14:47:13.817509
466	Other brand 4136728017	\N	\N	t	2026-10-15 14:47:24.301464+05:30	2026-10-15 14:47:24.28905	2026-10-15 14:47:24.301464
465	Brand 4136728017	\N	\N	t	2026-10-15 14:47:24.301798+05:30	2026-10-15 14:47:24.288779	2026-10-15 14:47:24.301798
464	Other brand 413672801	\N	\N	t	2026-10-15 14:47:24.31055+05:30	2026-10-15 14:47:24.147265	2026-10-15 14:47:24.31055
463	Brand 413672801	\N	\N	t	2026-10-15 14:47:24.310801+05:30	2026-10-15 14:47:24.145509	2026-10-15 14:47:24.310801
467	Test Brand 779042103 Updated	TC779042103	\N	t	2026-10-26 11:18:48.061863+05:30	2026-10-26 11:18:47.79173	2026-10-26 11:18:48.061863
470	Test Brand 779042103 Updated	TC779042103	\N	t	2026-10-26 11:18:48.064166+05:30	2026-10-26 11:18:48.063503	2026-10-26 11:18:48.064166
471	Test Brand Ref 859120709	\N	\N	t	2026-10-26 11:18:49.345415+05:30	2026-10-26 11:18:48.591381	2026-10-26 11:18:49.345415
473	Test Brand Ref 934860214	\N	\N	t	2026-10-26 11:18:49.352762+05:30	2026-10-26 11:18:49.349117	2026-10-26 11:18:49.352762
472	Test Brand Ref 934637713	\N	\N	t	2026-10-26 11:18:49.353956+05:30	2026-10-26 11:18:49.346667	2026-10-26 11:18:49.353956
474	Test Brand Ref 935448215	\N	\N	t	2026-10-26 11:18:49.356881+05:30	2026-10-26 11:18:49.354609	2026-10-26 11:18:49.356881
478	Other brand 9357578179	\N	\N	t	2026-10-26 11:18:53.051936+05:30	2026-10-26 11:18:51.53802	2026-10-26 11:18:53.051936
477	Brand 9357578179	\N	\N	t	2026-10-26 11:18:53.060776+05:30	2026-10-26 11:18:51.537221	2026-10-26 11:18:53.060776
476	Other brand 935757817	\N	\N	t	2026-10-26 11:18:53.066787+05:30	2026-10-26 11:18:49.380392	2026-10-26 11:18:53.066787
475	Brand 935757817	\N	\N	t	2026-10-26 11:18:53.067163+05:30	2026-10-26 11:18:49.370922	2026-10-26 11:18:53.067163
479	Test Brand Ref 331818520	\N	\N	t	2026-10-26 11:18:53.347092+05:30	2026-10-26 11:18:53.318783	2026-10-26 11:18:53.347092
481	Test Brand Ref 334902623	\N	\N	t	2026-10-26 11:18:53.394077+05:30	2026-10-26 11:18:53.349458	2026-10-26 11:18:53.394077
480	Test Brand Ref 334765122	\N	\N	t	2026-10-26 11:18:53.39444+05:30	2026-10-26 11:18:53.34798	2026-10-26 11:18:53.39444
483	Other brand 339451324	\N	\N	t	2026-10-26 11:18:53.59979+05:30	2026-10-26 11:18:53.396726	2026-10-26 11:18:53.59979
482	Brand 339451324	\N	\N	t	2026-10-26 11:18:53.600155+05:30	2026-10-26 11:18:53.396239	2026-10-26 11:18:53.600155
487	Other brand 3642381279	\N	\N	t	2026-10-26 11:18:53.744335+05:30	2026-10-26 11:18:53.6622	2026-10-26 11:18:53.744335
486	Brand 3642381279	\N	\N	t	2026-10-26 11:18:53.744816+05:30	2026-10-26 11:18:53.661797	2026-10-26 11:18:53.744816
485	Other brand 364238127	\N	\N	t	2026-10-26 11:18:53.771841+05:30	2026-10-26 11:18:53.644865	2026-10-26 11:18:53.771841
484	Brand 364238127	\N	\N	t	2026-10-26 11:18:53.772222+05:30	2026-10-26 11:18:53.644488	2026-10-26 11:18:53.772222
491	Other brand 3773809287	\N	\N	t	2026-10-26 11:18:54.345686+05:30	2026-10-26 11:18:54.326884	2026-10-26 11:18:54.345686
490	Brand 3773809287	\N	\N	t	2026-10-26 11:18:54.345985+05:30	2026-10-26 11:18:54.326552	2026-10-26 11:18:54.345985
489	Other brand 377380928	\N	\N	t	2026-10-26 11:18:54.357128+05:30	2026-10-26 11:18:53.776274	2026-10-26 11:18:54.357128
488	Brand 377380928	\N	\N	t	2026-10-26 11:18:54.357484+05:30	2026-10-26 11:18:53.775865	2026-10-26 11:18:54.357484
495	Other brand B464171434	\N	\N	t	2026-10-26 11:18:55.338328+05:30	2026-10-26 11:18:54.663204	2026-10-26 11:18:55.338328
494	Brand B464171434	\N	\N	t	2026-10-26 11:18:55.338679+05:30	2026-10-26 11:18:54.662875	2026-10-26 11:18:55.338679
493	Other brand A464171434	\N	\N	t	2026-10-26 11:18:55.346112+05:30	2026-10-26 11:18:54.647671	2026-10-26 11:18:55.346112
492	Brand A464171434	\N	\N	t	2026-10-26 11:18:55.346445+05:30	2026-10-26 11:18:54.6453	2026-10-26 11:18:55.346445
496	Test Brand 752750703 Updated	TC752750703	\N	t	2026-10-26 11:19:07.53609+05:30	2026-10-26 11:19:07.528292	2026-10-26 11:19:07.53609
499	Test Brand 752750703 Updated	TC752750703	\N	t	2026-10-26 11:19:07.537835+05:30	2026-10-26 11:19:07.537354	2026-10-26 11:19:07.537835
500	Test Brand Ref 755506409	\N	\N	t	2026-10-26 11:19:07.580633+05:30	2026-10-26 11:19:07.555251	2026-10-26 11:19:07.580633
502	Test Brand Ref 758275614	\N	\N	t	2026-10-26 11:19:07.585265+05:30	2026-10-26 11:19:07.582916	2026-10-26 11:19:07.585265
501	Test Brand Ref 758115813	\N	\N	t	2026-10-26 11:19:07.5861+05:30	2026-10-26 11:19:07.581601	2026-10-26 11:19:07.5861
503	Test Brand Ref 758648815	\N	\N	t	2026-10-26 11:19:07.588617+05:30	2026-10-26 11:19:07.586574	2026-10-26 11:19:07.588617
507	Other brand 7589203179	\N	\N	t	2026-10-26 11:19:07.690175+05:30	2026-10-26 11:19:07.624243	2026-10-26 11:19:07.690175
506	Brand 7589203179	\N	\N	t	2026-10-26 11:19:07.690478+05:30	2026-10-26 11:19:07.623869	2026-10-26 11:19:07.690478
505	Other brand 758920317	\N	\N	t	2026-10-26 11:19:07.694775+05:30	2026-10-26 11:19:07.5916	2026-10-26 11:19:07.694775
504	Brand 758920317	\N	\N	t	2026-10-26 11:19:07.695076+05:30	2026-10-26 11:19:07.591297	2026-10-26 11:19:07.695076
508	Test Brand Ref 771673520	\N	\N	t	2026-10-26 11:19:07.732407+05:30	2026-10-26 11:19:07.716916	2026-10-26 11:19:07.732407
510	Test Brand Ref 773310423	\N	\N	t	2026-10-26 11:19:07.741376+05:30	2026-10-26 11:19:07.733207	2026-10-26 11:19:07.741376
509	Test Brand Ref 773255522	\N	\N	t	2026-10-26 11:19:07.741624+05:30	2026-10-26 11:19:07.732857	2026-10-26 11:19:07.741624
512	Other brand 774162324	\N	\N	t	2026-10-26 11:19:07.79479+05:30	2026-10-26 11:19:07.743557	2026-10-26 11:19:07.79479
511	Brand 774162324	\N	\N	t	2026-10-26 11:19:07.795109+05:30	2026-10-26 11:19:07.743236	2026-10-26 11:19:07.795109
516	Other brand 7803718279	\N	\N	t	2026-10-26 11:19:07.850068+05:30	2026-10-26 11:19:07.815899	2026-10-26 11:19:07.850068
515	Brand 7803718279	\N	\N	t	2026-10-26 11:19:07.850366+05:30	2026-10-26 11:19:07.815626	2026-10-26 11:19:07.850366
514	Other brand 780371827	\N	\N	t	2026-10-26 11:19:07.858604+05:30	2026-10-26 11:19:07.805776	2026-10-26 11:19:07.858604
513	Brand 780371827	\N	\N	t	2026-10-26 11:19:07.858905+05:30	2026-10-26 11:19:07.805534	2026-10-26 11:19:07.858905
520	Other brand 7860508287	\N	\N	t	2026-10-26 11:19:07.931197+05:30	2026-10-26 11:19:07.920412	2026-10-26 11:19:07.931197
519	Brand 7860508287	\N	\N	t	2026-10-26 11:19:07.931469+05:30	2026-10-26 11:19:07.920124	2026-10-26 11:19:07.931469
518	Other brand 786050828	\N	\N	t	2026-10-26 11:19:07.93892+05:30	2026-10-26 11:19:07.862452	2026-10-26 11:19:07.93892
517	Brand 786050828	\N	\N	t	2026-10-26 11:19:07.939198+05:30	2026-10-26 11:19:07.862121	2026-10-26 11:19:07.939198
524	Other brand B799598534	\N	\N	t	2026-10-26 11:19:08.306662+05:30	2026-10-26 11:19:08.008125	2026-10-26 11:19:08.306662
523	Brand B799598534	\N	\N	t	2026-10-26 11:19:08.307+05:30	2026-10-26 11:19:08.007889	2026-10-26 11:19:08.307
522	Other brand A799598534	\N	\N	t	2026-10-26 11:19:08.314801+05:30	2026-10-26 11:19:07.998066	2026-10-26 11:19:08.314801
521	Brand A799598534	\N	\N	t	2026-10-26 11:19:08.315101+05:30	2026-10-26 11:19:07.99783	2026-10-26 11:19:08.315101
525	Test Brand 472480503 Updated	TC472480503	\N	t	2026-10-26 11:19:14.733068+05:30	2026-10-26 11:19:14.725331	2026-10-26 11:19:14.733068
528	Test Brand 472480503 Updated	TC472480503	\N	t	2026-10-26 11:19:14.73455+05:30	2026-10-26 11:19:14.734163	2026-10-26 11:19:14.73455
529	Test Brand Ref 474819609	\N	\N	t	2026-10-26 11:19:14.771345+05:30	2026-10-26 11:19:14.748613	2026-10-26 11:19:14.771345
531	Test Brand Ref 477343614	\N	\N	t	2026-10-26 11:19:14.77621+05:30	2026-10-26 11:19:14.773695	2026-10-26 11:19:14.77621
530	Test Brand Ref 477186813	\N	\N	t	2026-10-26 11:19:14.777169+05:30	2026-10-26 11:19:14.772392	2026-10-26 11:19:14.777169
532	Test Brand Ref 477715615	\N	\N	t	2026-10-26 11:19:14.78011+05:30	2026-10-26 11:19:14.777691	2026-10-26 11:19:14.78011
536	Other brand 4781290179	\N	\N	t	2026-10-26 11:19:14.875775+05:30	2026-10-26 11:19:14.812263	2026-10-26 11:19:14.875775
535	Brand 4781290179	\N	\N	t	2026-10-26 11:19:14.876072+05:30	2026-10-26 11:19:14.811891	2026-10-26 11:19:14.876072
534	Other brand 478129017	\N	\N	t	2026-10-26 11:19:14.880953+05:30	2026-10-26 11:19:14.783672	2026-10-26 11:19:14.880953
533	Brand 478129017	\N	\N	t	2026-10-26 11:19:14.881229+05:30	2026-10-26 11:19:14.78334	2026-10-26 11:19:14.881229
537	Test Brand Ref 490041320	\N	\N	t	2026-10-26 11:19:14.914958+05:30	2026-10-26 11:19:14.900826	2026-10-26 11:19:14.914958
539	Test Brand Ref 491542623	\N	\N	t	2026-10-26 11:19:14.92643+05:30	2026-10-26 11:19:14.916012	2026-10-26 11:19:14.92643
538	Test Brand Ref 491542622	\N	\N	t	2026-10-26 11:19:14.926666+05:30	2026-10-26 11:19:14.915618	2026-10-26 11:19:14.926666
541	Other brand 492645124	\N	\N	t	2026-10-26 11:19:14.978446+05:30	2026-10-26 11:19:14.928463	2026-10-26 11:19:14.978446
540	Brand 492645124	\N	\N	t	2026-10-26 11:19:14.978812+05:30	2026-10-26 11:19:14.928198	2026-10-26 11:19:14.978812
545	Other brand 4988501279	\N	\N	t	2026-10-26 11:19:15.036907+05:30	2026-10-26 11:19:15.001129	2026-10-26 11:19:15.036907
544	Brand 4988501279	\N	\N	t	2026-10-26 11:19:15.037222+05:30	2026-10-26 11:19:15.000798	2026-10-26 11:19:15.037222
543	Other brand 498850127	\N	\N	t	2026-10-26 11:19:15.041217+05:30	2026-10-26 11:19:14.990776	2026-10-26 11:19:15.041217
542	Brand 498850127	\N	\N	t	2026-10-26 11:19:15.041463+05:30	2026-10-26 11:19:14.990464	2026-10-26 11:19:15.041463
549	Other brand 5043304287	\N	\N	t	2026-10-26 11:19:15.110554+05:30	2026-10-26 11:19:15.101651	2026-10-26 11:19:15.110554
548	Brand 5043304287	\N	\N	t	2026-10-26 11:19:15.110738+05:30	2026-10-26 11:19:15.10139	2026-10-26 11:19:15.110738
547	Other brand 504330428	\N	\N	t	2026-10-26 11:19:15.120198+05:30	2026-10-26 11:19:15.045082	2026-10-26 11:19:15.120198
546	Brand 504330428	\N	\N	t	2026-10-26 11:19:15.120468+05:30	2026-10-26 11:19:15.044742	2026-10-26 11:19:15.120468
553	Other brand B517270534	\N	\N	t	2026-10-26 11:19:15.481477+05:30	2026-10-26 11:19:15.181521	2026-10-26 11:19:15.481477
552	Brand B517270534	\N	\N	t	2026-10-26 11:19:15.481732+05:30	2026-10-26 11:19:15.181326	2026-10-26 11:19:15.481732
551	Other brand A517270534	\N	\N	t	2026-10-26 11:19:15.485793+05:30	2026-10-26 11:19:15.174563	2026-10-26 11:19:15.485793
550	Brand A517270534	\N	\N	t	2026-10-26 11:19:15.485979+05:30	2026-10-26 11:19:15.174369	2026-10-26 11:19:15.485979
\.


--
-- Data for Name: breaks; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.breaks (id, user_id, name, start_time, end_time, status, is_deleted, deleted_at, created_at, updated_at, shift_id) FROM stdin;
\.


--
-- Data for Name: categories; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.categories (id, name, code, description, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
1	Test Category 121986100 Updated	TC121986100	\N	t	2026-10-12 17:48:44.136062+05:30	2026-10-12 17:48:44.124319	2026-10-12 17:48:44.136062
51	Test Category 173660100 Updated	TC173660100	\N	t	2026-10-13 18:00:14.204968+05:30	2026-10-13 18:00:14.175274	2026-10-13 18:00:14.204968
4	Test Category 121986100 Updated	TC121986100	\N	t	2026-10-12 17:48:44.138245+05:30	2026-10-12 17:48:44.137075	2026-10-12 17:48:44.138245
5	Test Category Ref 148465800	\N	\N	t	2026-10-12 17:48:44.160127+05:30	2026-10-12 17:48:44.148591	2026-10-12 17:48:44.160127
54	Test Category 173660100 Updated	TC173660100	\N	t	2026-10-13 18:00:14.206549+05:30	2026-10-13 18:00:14.206132	2026-10-13 18:00:14.206549
55	Test Category Ref 216880400	\N	\N	t	2026-10-13 18:00:14.237417+05:30	2026-10-13 18:00:14.21719	2026-10-13 18:00:14.237417
6	Test Category 662000300 Updated	TC662000300	\N	t	2026-10-12 17:48:50.67064+05:30	2026-10-12 17:48:50.663036	2026-10-12 17:48:50.67064
9	Test Category 662000300 Updated	TC662000300	\N	t	2026-10-12 17:48:50.672009+05:30	2026-10-12 17:48:50.671633	2026-10-12 17:48:50.672009
10	Test Category Ref 682313000	\N	\N	t	2026-10-12 17:48:50.695098+05:30	2026-10-12 17:48:50.682786	2026-10-12 17:48:50.695098
56	Test Category 561037401 Updated	TC561037401	\N	t	2026-10-13 18:01:25.622396+05:30	2026-10-13 18:01:25.612086	2026-10-13 18:01:25.622396
59	Test Category 561037401 Updated	TC561037401	\N	t	2026-10-13 18:01:25.623963+05:30	2026-10-13 18:01:25.623549	2026-10-13 18:01:25.623963
11	Test Category 250434800 Updated	TC250434800	\N	t	2026-10-12 17:48:53.259031+05:30	2026-10-12 17:48:53.251486	2026-10-12 17:48:53.259031
14	Test Category 250434800 Updated	TC250434800	\N	t	2026-10-12 17:48:53.260799+05:30	2026-10-12 17:48:53.260328	2026-10-12 17:48:53.260799
60	Test Category Ref 563496103	\N	\N	t	2026-10-13 18:01:25.646686+05:30	2026-10-13 18:01:25.635534	2026-10-13 18:01:25.646686
15	Test Category Ref 273755100	\N	\N	t	2026-10-12 17:48:53.2836+05:30	2026-10-12 17:48:53.27392	2026-10-12 17:48:53.2836
16	Test Category 895651600 Updated	TC895651600	\N	t	2026-10-12 17:48:55.90516+05:30	2026-10-12 17:48:55.896477	2026-10-12 17:48:55.90516
61	Test Category 965147001 Updated	TC965147001	\N	t	2026-10-13 18:01:39.663056+05:30	2026-10-13 18:01:39.65306	2026-10-13 18:01:39.663056
19	Test Category 895651600 Updated	TC895651600	\N	t	2026-10-12 17:48:55.906783+05:30	2026-10-12 17:48:55.906387	2026-10-12 17:48:55.906783
20	Test Category Ref 915794800	\N	\N	t	2026-10-12 17:48:55.926216+05:30	2026-10-12 17:48:55.91606	2026-10-12 17:48:55.926216
64	Test Category 965147001 Updated	TC965147001	\N	t	2026-10-13 18:01:39.664538+05:30	2026-10-13 18:01:39.664117	2026-10-13 18:01:39.664538
65	Test Category Ref 967432703	\N	\N	t	2026-10-13 18:01:39.684486+05:30	2026-10-13 18:01:39.674898	2026-10-13 18:01:39.684486
21	Test Category 582972500 Updated	TC582972500	\N	t	2026-10-13 11:20:45.600236+05:30	2026-10-13 11:20:45.5841	2026-10-13 11:20:45.600236
24	Test Category 582972500 Updated	TC582972500	\N	t	2026-10-13 11:20:45.601671+05:30	2026-10-13 11:20:45.60127	2026-10-13 11:20:45.601671
25	Test Category Ref 613390200	\N	\N	t	2026-10-13 11:20:45.625141+05:30	2026-10-13 11:20:45.613693	2026-10-13 11:20:45.625141
66	Test Category 714280902 Updated	TC714280902	\N	t	2026-10-13 18:01:47.15139+05:30	2026-10-13 18:01:47.143883	2026-10-13 18:01:47.15139
69	Test Category 714280902 Updated	TC714280902	\N	t	2026-10-13 18:01:47.152969+05:30	2026-10-13 18:01:47.152556	2026-10-13 18:01:47.152969
26	Test Category 592941600 Updated	TC592941600	\N	t	2026-10-13 13:25:36.603961+05:30	2026-10-13 13:25:36.593886	2026-10-13 13:25:36.603961
29	Test Category 592941600 Updated	TC592941600	\N	t	2026-10-13 13:25:36.605616+05:30	2026-10-13 13:25:36.605178	2026-10-13 13:25:36.605616
70	Test Category Ref 716261604	\N	\N	t	2026-10-13 18:01:47.173279+05:30	2026-10-13 18:01:47.162814	2026-10-13 18:01:47.173279
30	Test Category Ref 620100000	\N	\N	t	2026-10-13 13:25:36.633599+05:30	2026-10-13 13:25:36.620434	2026-10-13 13:25:36.633599
31	Test Category 291934700 Updated	TC291934700	\N	t	2026-10-13 13:25:45.300931+05:30	2026-10-13 13:25:45.292518	2026-10-13 13:25:45.300931
71	Test Category 763789402 Updated	TC763789402	\N	t	2026-10-14 09:37:37.742662+05:30	2026-10-14 09:37:37.639941	2026-10-14 09:37:37.742662
34	Test Category 291934700 Updated	TC291934700	\N	t	2026-10-13 13:25:45.302597+05:30	2026-10-13 13:25:45.302155	2026-10-13 13:25:45.302597
35	Test Category Ref 310467400	\N	\N	t	2026-10-13 13:25:45.3198+05:30	2026-10-13 13:25:45.311016	2026-10-13 13:25:45.3198
74	Test Category 763789402 Updated	TC763789402	\N	t	2026-10-14 09:37:38.13528+05:30	2026-10-14 09:37:38.126422	2026-10-14 09:37:38.13528
75	Test Category Ref 829975504	\N	\N	t	2026-10-14 09:37:38.474028+05:30	2026-10-14 09:37:38.300115	2026-10-14 09:37:38.474028
36	Test Category 47782400 Updated	TC47782400	\N	t	2026-10-13 14:57:56.059579+05:30	2026-10-13 14:57:56.048584	2026-10-13 14:57:56.059579
39	Test Category 47782400 Updated	TC47782400	\N	t	2026-10-13 14:57:56.061087+05:30	2026-10-13 14:57:56.060681	2026-10-13 14:57:56.061087
40	Test Category Ref 71207900	\N	\N	t	2026-10-13 14:57:56.082683+05:30	2026-10-13 14:57:56.071705	2026-10-13 14:57:56.082683
76	Test Category 620695402 Updated	TC620695402	\N	t	2026-10-14 09:38:36.217314+05:30	2026-10-14 09:38:36.207774	2026-10-14 09:38:36.217314
79	Test Category 620695402 Updated	TC620695402	\N	t	2026-10-14 09:38:36.218744+05:30	2026-10-14 09:38:36.21834	2026-10-14 09:38:36.218744
41	Test Category 42296300 Updated	TC42296300	\N	t	2026-10-13 15:14:27.051811+05:30	2026-10-13 15:14:27.042744	2026-10-13 15:14:27.051811
44	Test Category 42296300 Updated	TC42296300	\N	t	2026-10-13 15:14:27.053139+05:30	2026-10-13 15:14:27.052787	2026-10-13 15:14:27.053139
80	Test Category Ref 622788604	\N	\N	t	2026-10-14 09:38:36.240715+05:30	2026-10-14 09:38:36.228345	2026-10-14 09:38:36.240715
45	Test Category Ref 88364700	\N	\N	t	2026-10-13 15:14:27.115251+05:30	2026-10-13 15:14:27.088558	2026-10-13 15:14:27.115251
46	Test Category 710835100 Updated	TC710835100	\N	t	2026-10-13 15:48:34.727186+05:30	2026-10-13 15:48:34.711484	2026-10-13 15:48:34.727186
81	Test Category 997618802 Updated	TC997618802	\N	t	2026-10-14 11:57:30.003079+05:30	2026-10-14 11:57:29.978967	2026-10-14 11:57:30.003079
49	Test Category 710835100 Updated	TC710835100	\N	t	2026-10-13 15:48:34.728723+05:30	2026-10-13 15:48:34.728296	2026-10-13 15:48:34.728723
50	Test Category Ref 755702700	\N	\N	t	2026-10-13 15:48:34.779807+05:30	2026-10-13 15:48:34.755933	2026-10-13 15:48:34.779807
84	Test Category 997618802 Updated	TC997618802	\N	t	2026-10-14 11:57:30.005631+05:30	2026-10-14 11:57:30.005085	2026-10-14 11:57:30.005631
85	Test Category Ref 2833804	\N	\N	t	2026-10-14 11:57:30.051957+05:30	2026-10-14 11:57:30.028849	2026-10-14 11:57:30.051957
86	Test Category 54064502 Updated	TC54064502	\N	t	2026-10-14 12:07:00.561975+05:30	2026-10-14 12:07:00.541146	2026-10-14 12:07:00.561975
89	Test Category 54064502 Updated	TC54064502	\N	t	2026-10-14 12:07:00.564135+05:30	2026-10-14 12:07:00.563361	2026-10-14 12:07:00.564135
90	Test Category Ref 58690204	\N	\N	t	2026-10-14 12:07:00.613864+05:30	2026-10-14 12:07:00.587366	2026-10-14 12:07:00.613864
91	Test Category 881750402 Updated	TC881750402	\N	t	2026-10-14 12:41:48.843949+05:30	2026-10-14 12:41:48.818546	2026-10-14 12:41:48.843949
94	Test Category 881750402 Updated	TC881750402	\N	t	2026-10-14 12:41:48.845482+05:30	2026-10-14 12:41:48.844954	2026-10-14 12:41:48.845482
95	Test Category Ref 886697504	\N	\N	t	2026-10-14 12:41:48.89176+05:30	2026-10-14 12:41:48.8675	2026-10-14 12:41:48.89176
96	Test Category 829638802 Updated	TC829638802	\N	t	2026-10-14 16:09:28.318577+05:30	2026-10-14 16:09:28.296749	2026-10-14 16:09:28.318577
99	Test Category 829638802 Updated	TC829638802	\N	t	2026-10-14 16:09:28.319845+05:30	2026-10-14 16:09:28.319527	2026-10-14 16:09:28.319845
100	Test Category Ref 833006004	\N	\N	t	2026-10-14 16:09:28.353365+05:30	2026-10-14 16:09:28.330184	2026-10-14 16:09:28.353365
101	Test Category 750248402 Updated	TC750248402	\N	t	2026-10-15 10:20:47.541185+05:30	2026-10-15 10:20:47.503311	2026-10-15 10:20:47.541185
104	Test Category 750248402 Updated	TC750248402	\N	t	2026-10-15 10:20:47.542415+05:30	2026-10-15 10:20:47.542053	2026-10-15 10:20:47.542415
105	Test Category Ref 756454004	\N	\N	t	2026-10-15 10:20:47.593334+05:30	2026-10-15 10:20:47.565071	2026-10-15 10:20:47.593334
106	Test Category 559409502 Updated	TC559409502	\N	t	2026-10-15 12:22:15.618939+05:30	2026-10-15 12:22:15.594979	2026-10-15 12:22:15.618939
109	Test Category 559409502 Updated	TC559409502	\N	t	2026-10-15 12:22:15.620982+05:30	2026-10-15 12:22:15.620518	2026-10-15 12:22:15.620982
110	Test Category Ref 564520404	\N	\N	t	2026-10-15 12:22:15.68984+05:30	2026-10-15 12:22:15.645608	2026-10-15 12:22:15.68984
111	Test Category 677154102 Updated	TC677154102	\N	t	2026-10-15 12:22:26.780841+05:30	2026-10-15 12:22:26.772066	2026-10-15 12:22:26.780841
114	Test Category 677154102 Updated	TC677154102	\N	t	2026-10-15 12:22:26.78262+05:30	2026-10-15 12:22:26.782125	2026-10-15 12:22:26.78262
115	Test Category Ref 679874904	\N	\N	t	2026-10-15 12:22:26.810784+05:30	2026-10-15 12:22:26.799157	2026-10-15 12:22:26.810784
116	Test Category 522446602 Updated	TC522446602	\N	t	2026-10-15 12:46:25.237013+05:30	2026-10-15 12:46:25.225808	2026-10-15 12:46:25.237013
119	Test Category 522446602 Updated	TC522446602	\N	t	2026-10-15 12:46:25.238603+05:30	2026-10-15 12:46:25.238172	2026-10-15 12:46:25.238603
120	Test Category Ref 524749504	\N	\N	t	2026-10-15 12:46:25.260764+05:30	2026-10-15 12:46:25.247998	2026-10-15 12:46:25.260764
121	Test Category 303572302 Updated	TC303572302	\N	t	2026-10-15 14:47:13.046699+05:30	2026-10-15 14:47:13.036375	2026-10-15 14:47:13.046699
124	Test Category 303572302 Updated	TC303572302	\N	t	2026-10-15 14:47:13.048674+05:30	2026-10-15 14:47:13.048147	2026-10-15 14:47:13.048674
125	Test Category Ref 305947104	\N	\N	t	2026-10-15 14:47:13.072333+05:30	2026-10-15 14:47:13.059905	2026-10-15 14:47:13.072333
126	Test Category 715601902 Updated	TC715601902	\N	t	2026-10-26 11:18:47.773419+05:30	2026-10-26 11:18:47.156674	2026-10-26 11:18:47.773419
129	Test Category 715601902 Updated	TC715601902	\N	t	2026-10-26 11:18:47.788741+05:30	2026-10-26 11:18:47.787021	2026-10-26 11:18:47.788741
130	Test Category Ref 806484404	\N	\N	t	2026-10-26 11:18:48.34065+05:30	2026-10-26 11:18:48.065203	2026-10-26 11:18:48.34065
131	Test Category 751660302 Updated	TC751660302	\N	t	2026-10-26 11:19:07.525583+05:30	2026-10-26 11:19:07.517501	2026-10-26 11:19:07.525583
134	Test Category 751660302 Updated	TC751660302	\N	t	2026-10-26 11:19:07.527395+05:30	2026-10-26 11:19:07.526887	2026-10-26 11:19:07.527395
135	Test Category Ref 753804104	\N	\N	t	2026-10-26 11:19:07.552526+05:30	2026-10-26 11:19:07.538469	2026-10-26 11:19:07.552526
136	Test Category 471345402 Updated	TC471345402	\N	t	2026-10-26 11:19:14.722622+05:30	2026-10-26 11:19:14.713989	2026-10-26 11:19:14.722622
139	Test Category 471345402 Updated	TC471345402	\N	t	2026-10-26 11:19:14.72451+05:30	2026-10-26 11:19:14.724091	2026-10-26 11:19:14.72451
140	Test Category Ref 473451204	\N	\N	t	2026-10-26 11:19:14.746292+05:30	2026-10-26 11:19:14.735111	2026-10-26 11:19:14.746292
\.


--
-- Data for Name: category_machines; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.category_machines (id, category_id, machine_id, is_deleted, deleted_at, created_at) FROM stdin;
\.


--
-- Data for Name: clienteles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.clienteles (id, user_id, client_code, name, email, contact_number, address, country_name, state_name, city, status, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: cnc_variable_addresses; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.cnc_variable_addresses (id, variable_id, cnc_engine, controller_version_type, source, address, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
1	1	2	\N	nc	ns=2;s=/Channel/ProgramInfo/displProgLevel	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
2	2	2	1	plc	ns=2;s=/Random/Plc/DB3300.DBX3.0	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
3	2	2	2	plc	ns=2;s=/Random/Plc/DB21.DBX35.0	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
4	3	2	1	plc	ns=2;s=/Random/Plc/DB3300.DBX3.2	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
5	3	2	2	plc	ns=2;s=/Random/Plc/DB21.DBX35.2	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
6	4	2	1	plc	ns=2;s=/Random/Plc/DB3300.DBX1.5	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
7	4	2	2	plc	ns=2;s=/Random/Plc/DB21.DBX33.5	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
8	5	2	\N	nc	ns=2;s=/Channel/State/G0Mode	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
9	7	2	1	plc	ns=2;s=/Random/Plc/DB2600.DBX0.7	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
10	7	2	2	plc	ns=2;s=/Random/Plc/DB10.DBX56.6	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
11	8	2	\N	nc	ns=2;s=/Channel/ProgramModification/feedStopActive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
12	9	2	\N	nc	ns=2;s=/Channel/ProgramInfo/actBlock	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
13	10	2	\N	nc	ns=2;s=/Channel/GeometricAxis/feedRateOvr	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
14	11	2	\N	nc	ns=2;s=/Channel/State/searchRunMode	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
15	12	2	1	plc	ns=2;s=/Random/Plc/DB2700.DBX3.0	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
16	12	2	2	plc	ns=2;s=/Random/Plc/DB10.DBX109.0	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
17	13	2	\N	nc	ns=2;s=/Nck/AlarmEvent/textIndex	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
18	14	2	\N	nc	ns=2;s=/Bag/State/opMode	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
19	15	2	\N	nc	ns=2;s=/Channel/ProgramInfo/progName	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
20	16	2	\N	nc	ns=2;s=/Channel/Spindle/speedOvr	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
21	17	2	\N	nc	ns=2;s=/Channel/State/actToolIdent	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
22	19	2	\N	nc	ns=2;s=/Channel/State/chanStatus[u1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
23	21	2	1	plc	ns=2;s=/Random/Plc/DB3300.DBX3.4	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
24	21	2	2	plc	ns=2;s=/Random/Plc/DB21.DBX35.4	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
25	23	2	1	plc	ns=2;s=/Random/Plc/DB2700.DBX2.6	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
26	23	2	2	plc	ns=2;s=/Random/Plc/DB10.DBX108.6	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
27	24	2	1	plc	ns=2;s=/Random/Plc/M300.0	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
28	24	2	2	plc	ns=2;s=/Random/Plc/M15.0	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
29	26	2	\N	nc	ns=2;s=/Channel/Spindle/driveLoad[1,1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
30	27	2	\N	nc	ns=2;s=/Channel/State/feedRateIpoUnit	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
31	28	2	\N	nc	ns=2;s=/Channel/Spindle/actSpeed[1,1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
32	31	2	\N	plc	ns=2;s=/Random/Plc/DB9006.DBD8	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
33	32	2	\N	nc	ns=2;s=/Channel/MachineAxis/aaPowerSmooth[U1,1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
34	33	2	\N	nc	ns=2;s=/Channel/MachineAxis/aaPowerSmooth[U1,2]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
35	34	2	\N	nc	ns=2;s=/Channel/MachineAxis/aaPowerSmooth[U1,3]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
36	35	2	\N	nc	ns=2;s=/Channel/MachineAxis/aaLoadSmooth[U1,3]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
37	36	2	\N	nc	ns=2;s=/Channel/MachineAxis/aaLoadSmooth[U1,2]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
38	37	2	\N	nc	ns=2;s=/Channel/MachineAxis/aaLoadSmooth[U1,1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
39	39	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD8:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
40	40	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD0:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
41	41	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD108:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
42	42	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD12:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
43	43	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD16:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
44	44	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD28:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
45	45	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD4:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
46	46	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD124:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
47	47	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD112:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
48	48	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD20:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
49	49	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD24:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
50	50	2	\N	plc	ns=2;s=/Random/Plc/DB9011.DBB8	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
51	51	2	\N	plc	ns=2;s=/Random/Plc/DB9011.DBB9	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
52	52	2	\N	plc	ns=2;s=/Random/Plc/DB9011.DBW4	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
53	53	2	\N	plc	ns=2;s=/Random/Plc/DB9007.DBW2	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
54	54	2	\N	nc	ns=2;s=/Channel/State/actFeedRateIpo[U1,1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
55	55	2	\N	nc	ns=2;s=/Channel/State/progStatus	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
56	56	2	\N	nc	ns=2;s=/Channel/ChannelDiagnose/cuttingTime	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
57	57	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD8:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
58	58	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD52:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
59	59	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD104:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
60	60	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD16:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
61	61	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD68:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
62	62	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD72:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
63	63	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD128:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
64	64	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD132:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
65	65	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD136:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
66	66	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD140:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
67	67	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD144:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
68	68	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD148:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
69	69	2	\N	plc	ns=2;s=/Random/Plc/DB9004.DBD116:REAL[1]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
70	132	2	\N	nc	ns=2;s=/Channel/MachineAxis/aaLoadSmooth[U1,5]	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
71	205	2	\N	snapshot	TotalProgLines	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
72	14	1	\N	snapshot	MachineMode	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
73	25	0	\N	snapshot	AlarmNo	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
74	35	1	\N	snapshot	AxisLoadZPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
75	37	1	\N	snapshot	AxisLoadXPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
76	26	0	\N	snapshot	SpindleLoadPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
77	55	3	\N	snapshot	ProcStatus	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
78	205	0	\N	snapshot	TotalProgLines	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
79	202	3	\N	snapshot	RequiredPartCount	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
80	26	2	\N	snapshot	SpindleLoadPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
81	25	2	\N	snapshot	AlarmNo	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
82	201	1	\N	snapshot	ProgramPartCount	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
83	55	1	\N	snapshot	ProcStatus	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
84	201	3	\N	snapshot	ProgramPartCount	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
85	202	1	\N	snapshot	RequiredPartCount	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
86	204	2	\N	snapshot	CurProgLine	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
87	28	2	\N	snapshot	SpindeOverrideActual	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
88	14	3	\N	snapshot	MachineMode	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
89	204	0	\N	snapshot	CurProgLine	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
90	35	3	\N	snapshot	AxisLoadZPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
91	28	0	\N	snapshot	SpindeOverrideActual	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
92	37	3	\N	snapshot	AxisLoadXPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
93	15	1	\N	snapshot	ProgName	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
94	36	1	\N	snapshot	AxisLoadYPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
95	200	1	\N	snapshot	IsEmergency	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
96	10	0	\N	snapshot	FeedRatePercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
97	207	2	\N	snapshot	AlarmMsg	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
98	206	3	\N	snapshot	ActiveProgPath	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
99	16	1	\N	snapshot	SpindeOverridePercentage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
100	54	1	\N	snapshot	FeedRateActual	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
101	10	2	\N	snapshot	FeedRatePercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
102	207	0	\N	snapshot	AlarmMsg	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
103	203	2	\N	snapshot	ToolNumber	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
104	16	3	\N	snapshot	SpindeOverridePercentage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
105	54	3	\N	snapshot	FeedRateActual	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
106	200	3	\N	snapshot	IsEmergency	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
107	203	0	\N	snapshot	ToolNumber	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
108	15	3	\N	snapshot	ProgName	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
109	36	3	\N	snapshot	AxisLoadYPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
110	206	1	\N	snapshot	ActiveProgPath	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
111	206	0	\N	snapshot	ActiveProgPath	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
112	10	3	\N	snapshot	FeedRatePercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
113	203	1	\N	snapshot	ToolNumber	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
114	207	3	\N	snapshot	AlarmMsg	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
115	206	2	\N	snapshot	ActiveProgPath	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
116	54	0	\N	snapshot	FeedRateActual	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
117	207	1	\N	snapshot	AlarmMsg	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
118	200	2	\N	snapshot	IsEmergency	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
119	16	0	\N	snapshot	SpindeOverridePercentage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
120	15	2	\N	snapshot	ProgName	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
121	36	2	\N	snapshot	AxisLoadYPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
122	10	1	\N	snapshot	FeedRatePercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
123	54	2	\N	snapshot	FeedRateActual	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
124	15	0	\N	snapshot	ProgName	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
125	36	0	\N	snapshot	AxisLoadYPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
126	203	3	\N	snapshot	ToolNumber	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
127	16	2	\N	snapshot	SpindeOverridePercentage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
128	200	0	\N	snapshot	IsEmergency	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
129	202	2	\N	snapshot	RequiredPartCount	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
130	26	3	\N	snapshot	SpindleLoadPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
131	204	1	\N	snapshot	CurProgLine	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
132	28	1	\N	snapshot	SpindeOverrideActual	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
133	25	3	\N	snapshot	AlarmNo	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
134	55	2	\N	snapshot	ProcStatus	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
135	202	0	\N	snapshot	RequiredPartCount	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
136	205	3	\N	snapshot	TotalProgLines	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
137	55	0	\N	snapshot	ProcStatus	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
138	35	2	\N	snapshot	AxisLoadZPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
139	37	2	\N	snapshot	AxisLoadXPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
140	201	0	\N	snapshot	ProgramPartCount	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
141	205	1	\N	snapshot	TotalProgLines	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
142	14	2	\N	snapshot	MachineMode	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
143	25	1	\N	snapshot	AlarmNo	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
144	201	2	\N	snapshot	ProgramPartCount	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
145	37	0	\N	snapshot	AxisLoadXPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
146	26	1	\N	snapshot	SpindleLoadPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
147	204	3	\N	snapshot	CurProgLine	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
148	35	0	\N	snapshot	AxisLoadZPercetnage	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
149	28	3	\N	snapshot	SpindeOverrideActual	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
150	14	0	\N	snapshot	MachineMode	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
231	218	0	\N	snapshot	DistToGo[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
232	210	1	\N	snapshot	MachPos[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
233	215	1	\N	snapshot	RelPos[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
234	213	0	\N	snapshot	AbsPos[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
235	218	2	\N	snapshot	DistToGo[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
236	217	3	\N	snapshot	DistToGo[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
237	216	3	\N	snapshot	RelPos[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
238	213	2	\N	snapshot	AbsPos[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
239	212	3	\N	snapshot	AbsPos[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
240	209	0	\N	snapshot	MachPos[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
241	217	1	\N	snapshot	DistToGo[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
242	214	2	\N	snapshot	RelPos[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
243	212	1	\N	snapshot	AbsPos[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
244	216	1	\N	snapshot	RelPos[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
245	214	0	\N	snapshot	RelPos[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
246	209	2	\N	snapshot	MachPos[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
247	210	3	\N	snapshot	MachPos[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
248	215	3	\N	snapshot	RelPos[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
249	211	1	\N	snapshot	AbsPos[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
250	219	0	\N	snapshot	DistToGo[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
251	208	1	\N	snapshot	MachPos[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
252	219	2	\N	snapshot	DistToGo[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
253	208	3	\N	snapshot	MachPos[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
254	211	3	\N	snapshot	AbsPos[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
255	219	3	\N	snapshot	DistToGo[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
256	208	0	\N	snapshot	MachPos[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
257	211	2	\N	snapshot	AbsPos[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
258	208	2	\N	snapshot	MachPos[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
259	219	1	\N	snapshot	DistToGo[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
260	211	0	\N	snapshot	AbsPos[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
261	216	2	\N	snapshot	RelPos[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
262	213	3	\N	snapshot	AbsPos[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
263	212	2	\N	snapshot	AbsPos[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
264	218	3	\N	snapshot	DistToGo[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
265	217	2	\N	snapshot	DistToGo[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
266	214	1	\N	snapshot	RelPos[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
267	212	0	\N	snapshot	AbsPos[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
268	216	0	\N	snapshot	RelPos[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
269	209	1	\N	snapshot	MachPos[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
270	217	0	\N	snapshot	DistToGo[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
271	210	2	\N	snapshot	MachPos[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
272	215	2	\N	snapshot	RelPos[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
273	209	3	\N	snapshot	MachPos[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
274	215	0	\N	snapshot	RelPos[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
275	210	0	\N	snapshot	MachPos[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
276	213	1	\N	snapshot	AbsPos[2]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
277	218	1	\N	snapshot	DistToGo[1]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
278	214	3	\N	snapshot	RelPos[0]	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
\.


--
-- Data for Name: cnc_variables; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.cnc_variables (id, code, name, data_type, unit, category, store_mode, deadband, min_interval_ms, remarks, status, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
1	ProgLevel	Program level	number	\N	state	1	\N	0	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
2	cycleStart	Cycle start	bool	\N	state	0	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
3	cycleStop	Cycle stop	bool	\N	state	0	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
4	cycleCondition	Cycle condition	bool	\N	state	0	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
5	rapidMode	Rapid mode (G0)	bool	\N	state	1	\N	0	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
7	protectionLevel5	Protection level 5	bool	\N	state	0	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
8	feedStopActive	Feed stop active	bool	\N	state	0	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
9	actBlock	Active block	text	\N	process	0	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
10	feedRateOvr	Feed rate override	number	%	process	3	\N	0	Dashboard And Chart	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
11	searchRunMode	Search run mode	number	\N	state	0	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
12	nckAlarm	NCK alarm	bool	\N	alarm	0	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
13	allAlarmNo	All alarm numbers	number	\N	alarm	0	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
14	opMode	Operating mode (0 JOG, 1 MDA, 2 AUTO)	number	\N	state	1	\N	0	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
15	progName	Program name	text	\N	state	1	\N	0	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
16	speedOvr	Spindle override	number	%	process	3	\N	0	Only Dashboard	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
17	actToolIdent	Active tool ident	text	\N	process	1	\N	0	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
19	chanStatus	Channel status	number	\N	state	0	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
21	noProRun	No program run	bool	\N	state	0	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
23	driveReady	Drive ready	bool	\N	state	0	\N	0	=1 when drive ready  =0 when drive not ready	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
24	OEMAlarmMCDown	OEM alarm machine down	bool	\N	alarm	0	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
25	Alarm	Alarm number (0 = none)	number	\N	alarm	1	\N	0	DLL snapshot AlarmNo	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
26	SpindleLoad	Spindle load	number	%	process	3	2	1000	Only Dashboard	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
27	FeedRev	Feed rate unit	number	\N	process	0	\N	0	Only Dashboard	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
31	HeadstockTemp	Headstock temperature	number	°C	health	2	\N	0	Senser Variable	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
32	axPowerX	X axis power	number	\N	process	0	\N	0	Only For Dashboard	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
33	axPowerY	Y axis power	number	\N	process	0	\N	0	Only For Dashboard	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
34	axPowerZ	Z axis power	number	\N	process	0	\N	0	Only For Dashboard	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
35	axLoadZ	Z axis load	number	%	process	3	2	1000	Only For Dashboard	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
36	axLoadY	Y axis load	number	%	process	3	2	1000	Only For Dashboard	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
37	axLoadX	X axis load	number	%	process	3	2	1000	Only For Dashboard	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
39	hydPressure	Hydraulic system pressure	number	bar	health	2	\N	60000	System Pressure-Real Time	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
40	hydTemp	Tank oil temperature	number	°C	health	2	\N	300000	Tank Oil Temperature-Real Time	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
41	elePaTemp	Electrical panel temperature	number	°C	health	2	\N	300000	Electrical Panel Tempurature-Real Time	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
42	PnePress	Pneumatic pressure	number	bar	health	2	\N	60000	Pneumatic Pressure-Real Time	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
43	CTSPressure	CTS pressure	number	bar	health	3	\N	30000	CTS Pressure-Real Time-Coolant Flow Pressure Status	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
44	SpVibr	Spindle vibration	number	\N	health	3	\N	1000	Spindle Vibration-Real Time	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
45	SPBeTemp	Spindle bearing temperature	number	°C	health	2	\N	300000	Spindle Bearing Temparture-Real Time	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
46	SPMotorTemp	Spindle motor temperature	number	°C	health	2	\N	120000	Spindle Motor Temparture-Real Time	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
47	ChillerTemp	Chiller temperature	number	°C	health	2	\N	300000	Chiller Temperature-Real Time	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
48	CFBRate	Chiller flow bearing rate	number	\N	health	2	\N	60000	Chiller Flow Bearing Rate-Real Time	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
49	CFMRate	Chiller flow motor rate	number	\N	health	2	\N	60000	Chiller Flow Motor Rate-Real Time	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
50	MMode	Main mode (PLC)	number	\N	state	1	\N	0	Main Mode	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
51	SMode	Sub mode (PLC)	number	\N	state	1	\N	0	Sub MODE	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
52	DownRe	Downtime reason (PLC)	number	\N	state	1	\N	0	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
53	TaskList	Task list (PLC)	number	\N	state	1	\N	0	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
55	proStatus	Program status (0 Reset, 1 Stop, 2 Active, 3 Waiting, 4 Interrupted)	number	\N	state	1	\N	0	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
56	cuttingTime	Cutting time	number	s	process	1	\N	0	\N	inactive	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
57	Hyd_act_pre	Turning hydraulic actual pressure	number	bar	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
58	Hyd_set_pre	Turning hydraulic set pressure	number	bar	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
59	Hyd_rst_pre	Turning hydraulic reset pressure	number	bar	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
60	CTS_act_pre	Turning CTS actual pressure	number	bar	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
61	CTS_high_pre	Turning CTS high pressure	number	bar	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
62	CTS_low_pre	Turning CTS low pressure	number	bar	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
63	Chuck_id_act_pre	Turning chuck ID actual pressure	number	bar	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
64	chuck_id_set_pre	Turning chuck ID set pressure	number	bar	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
65	chuck_id_rest_pre	Turning chuck ID reset pressure	number	bar	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
66	chuck_od_act_pre	Turning chuck OD actual pressure	number	bar	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
67	chuck_od_set_pre	Turning chuck OD set pressure	number	bar	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
68	chuck_od_rest_pre	Turning chuck OD reset pressure	number	bar	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
69	ele_panel_set_temp	Electrical panel set temperature	number	°C	health	2	\N	60000	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
132	axLoadA	A axis load	number	%	process	3	2	1000	Only For Dashboard	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
200	isEmergency	Emergency stop	bool	\N	alarm	1	\N	0	DLL snapshot IsEmergency	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
201	partCount	Part count	number	\N	process	1	\N	0	DLL snapshot ProgramPartCount	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
202	requiredPartCount	Required part count	number	\N	process	1	\N	0	DLL snapshot RequiredPartCount	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
203	toolNumber	Tool number	number	\N	process	1	\N	0	DLL snapshot ToolNumber	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
206	progPath	Active program path	text	\N	state	1	\N	0	DLL snapshot ActiveProgPath	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
207	alarmMsg	Alarm message	text	\N	alarm	1	\N	0	DLL snapshot AlarmMsg	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 13:10:03.590366
28	SpindleRpm	Spindle speed	number	rpm	process	1	\N	0	Only For Dashboard	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 16:13:49.869658
54	actFeedRate	Actual feed rate	number	mm/min	process	1	\N	0	\N	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 16:13:49.869658
204	curProgLine	Current program line	number	\N	process	1	\N	0	DLL snapshot CurProgLine	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 16:13:49.869658
205	totalProgLines	Total program lines	number	\N	process	1	\N	0	DLL snapshot TotalProgLines	active	f	\N	2026-10-23 13:10:03.590366	2026-10-23 16:13:49.869658
208	machPosX	X axis machine position (MCS)	number	\N	process	1	\N	0	DLL snapshot MachPos[0]	active	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
209	machPosY	Y axis machine position (MCS)	number	\N	process	1	\N	0	DLL snapshot MachPos[1]	active	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
210	machPosZ	Z axis machine position (MCS)	number	\N	process	1	\N	0	DLL snapshot MachPos[2]	active	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
211	absPosX	X axis work position (WCS)	number	\N	process	1	\N	0	DLL snapshot AbsPos[0]	active	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
212	absPosY	Y axis work position (WCS)	number	\N	process	1	\N	0	DLL snapshot AbsPos[1]	active	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
213	absPosZ	Z axis work position (WCS)	number	\N	process	1	\N	0	DLL snapshot AbsPos[2]	active	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
214	relPosX	X axis relative position	number	\N	process	1	\N	0	DLL snapshot RelPos[0]	active	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
215	relPosY	Y axis relative position	number	\N	process	1	\N	0	DLL snapshot RelPos[1]	active	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
216	relPosZ	Z axis relative position	number	\N	process	1	\N	0	DLL snapshot RelPos[2]	active	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
217	distToGoX	X axis distance to go	number	\N	process	1	\N	0	DLL snapshot DistToGo[0]	active	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
218	distToGoY	Y axis distance to go	number	\N	process	1	\N	0	DLL snapshot DistToGo[1]	active	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
219	distToGoZ	Z axis distance to go	number	\N	process	1	\N	0	DLL snapshot DistToGo[2]	active	f	\N	2026-10-26 14:49:39.675928	2026-10-26 14:49:39.675928
\.


--
-- Data for Name: company_profiles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.company_profiles (id, user_id, gst_number, pan_number, website, finix_id, is_deleted, deleted_at, created_at, updated_at, company_name) FROM stdin;
\.


--
-- Data for Name: controller_products; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.controller_products (id, controller_id, product_id, is_deleted, deleted_at, created_at) FROM stdin;
\.


--
-- Data for Name: controllers; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.controllers (id, name, brand_id, description, is_deleted, deleted_at, created_at, updated_at, cnc_engine) FROM stdin;
208	Other Model Controller 765262501	212	\N	t	2026-10-14 12:55:27.694929+05:30	2026-10-14 12:55:27.663145	2026-10-23 13:10:03.590366	\N
207	Model Controller 765262501	212	\N	t	2026-10-14 12:55:27.695547+05:30	2026-10-14 12:55:27.660518	2026-10-23 13:10:03.590366	\N
151	FANUC 1	63	\N	f	\N	2026-10-14 10:36:36.123204	2026-10-23 13:00:21.952905	1
162	Spare Controller 12098819	164	\N	t	2026-10-14 11:57:30.131973+05:30	2026-10-14 11:57:30.122472	2026-10-23 13:10:03.590366	\N
161	Renamed Controller 12098819	164	\N	t	2026-10-14 11:57:30.132485+05:30	2026-10-14 11:57:30.122021	2026-10-23 13:10:03.590366	\N
164	Other controller 13336822	167	\N	t	2026-10-14 11:57:30.217293+05:30	2026-10-14 11:57:30.136215	2026-10-23 13:10:03.590366	\N
163	Controller 13336822	166	\N	t	2026-10-14 11:57:30.217574+05:30	2026-10-14 11:57:30.135933	2026-10-23 13:10:03.590366	\N
210	Other controller 769633603	214	\N	t	2026-10-14 12:55:27.777397+05:30	2026-10-14 12:55:27.703651	2026-10-23 13:10:03.590366	\N
209	Controller 769633603	213	\N	t	2026-10-14 12:55:27.77767+05:30	2026-10-14 12:55:27.703065	2026-10-23 13:10:03.590366	\N
165	Test Controller 61794610 Updated	172	\N	t	2026-10-14 12:07:00.65904+05:30	2026-10-14 12:07:00.618842	2026-10-23 13:10:03.590366	\N
167	Test Controller 61794610 Updated	172	\N	t	2026-10-14 12:07:00.662266+05:30	2026-10-14 12:07:00.661146	2026-10-23 13:10:03.590366	\N
169	Test Controller 66307212	174	\N	t	2026-10-14 12:07:00.668984+05:30	2026-10-14 12:07:00.666686	2026-10-23 13:10:03.590366	\N
168	Test Controller 66307212	173	\N	t	2026-10-14 12:07:00.670292+05:30	2026-10-14 12:07:00.664272	2026-10-23 13:10:03.590366	\N
214	Other controller 7779789049	218	\N	t	2026-10-14 12:55:27.835005+05:30	2026-10-14 12:55:27.7968	2026-10-23 13:10:03.590366	\N
170	Test Controller 67168516 840D	175	\N	t	2026-10-14 12:07:00.674911+05:30	2026-10-14 12:07:00.672293	2026-10-23 13:10:03.590366	\N
213	Controller 7779789049	217	\N	t	2026-10-14 12:55:27.835311+05:30	2026-10-14 12:55:27.796569	2026-10-23 13:10:03.590366	\N
212	Other controller 777978904	216	\N	t	2026-10-14 12:55:27.838957+05:30	2026-10-14 12:55:27.781975	2026-10-23 13:10:03.590366	\N
172	Other Model Controller 68041017	176	\N	t	2026-10-14 12:07:00.715799+05:30	2026-10-14 12:07:00.686922	2026-10-23 13:10:03.590366	\N
171	Model Controller 68041017	176	\N	t	2026-10-14 12:07:00.716531+05:30	2026-10-14 12:07:00.682926	2026-10-23 13:10:03.590366	\N
211	Controller 777978904	215	\N	t	2026-10-14 12:55:27.839219+05:30	2026-10-14 12:55:27.781676	2026-10-23 13:10:03.590366	\N
174	Spare Controller 71813419	177	\N	t	2026-10-14 12:07:00.731294+05:30	2026-10-14 12:07:00.720475	2026-10-23 13:10:03.590366	\N
173	Renamed Controller 71813419	177	\N	t	2026-10-14 12:07:00.732996+05:30	2026-10-14 12:07:00.7196	2026-10-23 13:10:03.590366	\N
176	Other controller 73394922	180	\N	t	2026-10-14 12:07:00.818114+05:30	2026-10-14 12:07:00.739493	2026-10-23 13:10:03.590366	\N
175	Controller 73394922	179	\N	t	2026-10-14 12:07:00.818477+05:30	2026-10-14 12:07:00.73906	2026-10-23 13:10:03.590366	\N
218	Other controller 161897019	222	\N	t	2026-10-14 15:27:40.360106+05:30	2026-10-14 15:27:40.272779	2026-10-23 13:10:03.590366	\N
217	Controller 161897019	221	\N	t	2026-10-14 15:27:40.360537+05:30	2026-10-14 15:27:40.272305	2026-10-23 13:10:03.590366	\N
216	Other controller 16189701	220	\N	t	2026-10-14 15:27:40.365898+05:30	2026-10-14 15:27:40.212762	2026-10-23 13:10:03.590366	\N
215	Controller 16189701	219	\N	t	2026-10-14 15:27:40.366467+05:30	2026-10-14 15:27:40.199703	2026-10-23 13:10:03.590366	\N
180	Other controller B83246528	184	\N	t	2026-10-14 12:07:01.145316+05:30	2026-10-14 12:07:00.852192	2026-10-23 13:10:03.590366	\N
179	Controller B83246528	183	\N	t	2026-10-14 12:07:01.145599+05:30	2026-10-14 12:07:00.851924	2026-10-23 13:10:03.590366	\N
178	Other controller A83246528	182	\N	t	2026-10-14 12:07:01.150815+05:30	2026-10-14 12:07:00.834629	2026-10-23 13:10:03.590366	\N
177	Controller A83246528	181	\N	t	2026-10-14 12:07:01.151138+05:30	2026-10-14 12:07:00.834388	2026-10-23 13:10:03.590366	\N
182	Other controller 847312702	186	\N	t	2026-10-14 12:07:08.562172+05:30	2026-10-14 12:07:08.479533	2026-10-23 13:10:03.590366	\N
181	Controller 847312702	185	\N	t	2026-10-14 12:07:08.562546+05:30	2026-10-14 12:07:08.476646	2026-10-23 13:10:03.590366	\N
220	Other Model Controller 36865502	223	\N	t	2026-10-14 15:27:40.398986+05:30	2026-10-14 15:27:40.373112	2026-10-23 13:10:03.590366	\N
219	Model Controller 36865502	223	\N	t	2026-10-14 15:27:40.399639+05:30	2026-10-14 15:27:40.371661	2026-10-23 13:10:03.590366	\N
186	Other controller B857087506	190	\N	t	2026-10-14 12:07:08.862778+05:30	2026-10-14 12:07:08.586465	2026-10-23 13:10:03.590366	\N
185	Controller B857087506	189	\N	t	2026-10-14 12:07:08.863022+05:30	2026-10-14 12:07:08.586167	2026-10-23 13:10:03.590366	\N
184	Other controller A857087506	188	\N	t	2026-10-14 12:07:08.867521+05:30	2026-10-14 12:07:08.57345	2026-10-23 13:10:03.590366	\N
183	Controller A857087506	187	\N	t	2026-10-14 12:07:08.867844+05:30	2026-10-14 12:07:08.573109	2026-10-23 13:10:03.590366	\N
222	Other controller 40066304	225	\N	t	2026-10-14 15:27:40.469184+05:30	2026-10-14 15:27:40.411267	2026-10-23 13:10:03.590366	\N
221	Controller 40066304	224	\N	t	2026-10-14 15:27:40.469481+05:30	2026-10-14 15:27:40.41087	2026-10-23 13:10:03.590366	\N
187	Test Controller 889635110 Updated	195	\N	t	2026-10-14 12:41:48.933816+05:30	2026-10-14 12:41:48.897101	2026-10-23 13:10:03.590366	\N
189	Test Controller 889635110 Updated	195	\N	t	2026-10-14 12:41:48.937419+05:30	2026-10-14 12:41:48.936217	2026-10-23 13:10:03.590366	\N
191	Test Controller 893835412	197	\N	t	2026-10-14 12:41:48.942734+05:30	2026-10-14 12:41:48.940856	2026-10-23 13:10:03.590366	\N
190	Test Controller 893835412	196	\N	t	2026-10-14 12:41:48.944417+05:30	2026-10-14 12:41:48.939404	2026-10-23 13:10:03.590366	\N
226	Other controller 471232059	229	\N	t	2026-10-14 15:27:40.542741+05:30	2026-10-14 15:27:40.485789	2026-10-23 13:10:03.590366	\N
192	Test Controller 894608716 840D	198	\N	t	2026-10-14 12:41:48.947827+05:30	2026-10-14 12:41:48.946633	2026-10-23 13:10:03.590366	\N
225	Controller 471232059	228	\N	t	2026-10-14 15:27:40.543027+05:30	2026-10-14 15:27:40.485542	2026-10-23 13:10:03.590366	\N
224	Other controller 47123205	227	\N	t	2026-10-14 15:27:40.547215+05:30	2026-10-14 15:27:40.474345	2026-10-23 13:10:03.590366	\N
194	Other Model Controller 894911517	199	\N	t	2026-10-14 12:41:48.978119+05:30	2026-10-14 12:41:48.951146	2026-10-23 13:10:03.590366	\N
193	Model Controller 894911517	199	\N	t	2026-10-14 12:41:48.97865+05:30	2026-10-14 12:41:48.95027	2026-10-23 13:10:03.590366	\N
223	Controller 47123205	226	\N	t	2026-10-14 15:27:40.547645+05:30	2026-10-14 15:27:40.474108	2026-10-23 13:10:03.590366	\N
196	Spare Controller 897943019	200	\N	t	2026-10-14 12:41:48.991863+05:30	2026-10-14 12:41:48.980883	2026-10-23 13:10:03.590366	\N
195	Renamed Controller 897943019	200	\N	t	2026-10-14 12:41:48.99232+05:30	2026-10-14 12:41:48.98043	2026-10-23 13:10:03.590366	\N
198	Other controller 899315822	203	\N	t	2026-10-14 12:41:49.094886+05:30	2026-10-14 12:41:48.996006	2026-10-23 13:10:03.590366	\N
197	Controller 899315822	202	\N	t	2026-10-14 12:41:49.095148+05:30	2026-10-14 12:41:48.995687	2026-10-23 13:10:03.590366	\N
230	Other controller 1932926019	233	\N	t	2026-10-14 15:28:02.065073+05:30	2026-10-14 15:28:01.994946	2026-10-23 13:10:03.590366	\N
229	Controller 1932926019	232	\N	t	2026-10-14 15:28:02.065405+05:30	2026-10-14 15:28:01.99459	2026-10-23 13:10:03.590366	\N
228	Other controller 193292601	231	\N	t	2026-10-14 15:28:02.070002+05:30	2026-10-14 15:28:01.948253	2026-10-23 13:10:03.590366	\N
227	Controller 193292601	230	\N	t	2026-10-14 15:28:02.070292+05:30	2026-10-14 15:28:01.94404	2026-10-23 13:10:03.590366	\N
202	Other controller B911479328	207	\N	t	2026-10-14 12:41:49.447056+05:30	2026-10-14 12:41:49.138936	2026-10-23 13:10:03.590366	\N
201	Controller B911479328	206	\N	t	2026-10-14 12:41:49.44736+05:30	2026-10-14 12:41:49.138591	2026-10-23 13:10:03.590366	\N
200	Other controller A911479328	205	\N	t	2026-10-14 12:41:49.453186+05:30	2026-10-14 12:41:49.117497	2026-10-23 13:10:03.590366	\N
199	Controller A911479328	204	\N	t	2026-10-14 12:41:49.45359+05:30	2026-10-14 12:41:49.117133	2026-10-23 13:10:03.590366	\N
232	Other Model Controller 207266002	234	\N	t	2026-10-14 15:28:02.088879+05:30	2026-10-14 15:28:02.074872	2026-10-23 13:10:03.590366	\N
231	Model Controller 207266002	234	\N	t	2026-10-14 15:28:02.089332+05:30	2026-10-14 15:28:02.073992	2026-10-23 13:10:03.590366	\N
233	Controller 209017604	235	\N	t	2026-10-14 15:28:02.139367+05:30	2026-10-14 15:28:02.092286	2026-10-23 13:10:03.590366	\N
282	Other controller 5216632019	285	\N	t	2026-10-14 16:26:15.711988+05:30	2026-10-14 16:26:15.581914	2026-10-23 13:10:03.590366	\N
281	Controller 5216632019	284	\N	t	2026-10-14 16:26:15.712529+05:30	2026-10-14 16:26:15.581212	2026-10-23 13:10:03.590366	\N
280	Other controller 521663201	283	\N	t	2026-10-14 16:26:15.71938+05:30	2026-10-14 16:26:15.313366	2026-10-23 13:10:03.590366	\N
238	Other controller 2140857059	240	\N	t	2026-10-14 15:28:02.187872+05:30	2026-10-14 15:28:02.155015	2026-10-23 13:10:03.590366	\N
237	Controller 2140857059	239	\N	t	2026-10-14 15:28:02.188085+05:30	2026-10-14 15:28:02.154694	2026-10-23 13:10:03.590366	\N
236	Other controller 214085705	238	\N	t	2026-10-14 15:28:02.191517+05:30	2026-10-14 15:28:02.143713	2026-10-23 13:10:03.590366	\N
235	Controller 214085705	237	\N	t	2026-10-14 15:28:02.191717+05:30	2026-10-14 15:28:02.143453	2026-10-23 13:10:03.590366	\N
279	Controller 521663201	282	\N	t	2026-10-14 16:26:15.719706+05:30	2026-10-14 16:26:15.291093	2026-10-23 13:10:03.590366	\N
284	Other controller 572189502	287	\N	t	2026-10-14 16:26:15.773306+05:30	2026-10-14 16:26:15.724676	2026-10-23 13:10:03.590366	\N
242	Other controller 1589422019	244	\N	t	2026-10-14 15:41:11.777948+05:30	2026-10-14 15:41:11.68771	2026-10-23 13:10:03.590366	\N
241	Controller 1589422019	243	\N	t	2026-10-14 15:41:11.778935+05:30	2026-10-14 15:41:11.687291	2026-10-23 13:10:03.590366	\N
240	Other controller 158942201	242	\N	t	2026-10-14 15:41:11.783161+05:30	2026-10-14 15:41:11.634122	2026-10-23 13:10:03.590366	\N
239	Controller 158942201	241	\N	t	2026-10-14 15:41:11.7834+05:30	2026-10-14 15:41:11.621165	2026-10-23 13:10:03.590366	\N
234	Other controller 209017604	236	\N	t	2026-10-14 15:28:02.138951+05:30	2026-10-14 15:28:02.09369	2026-10-23 13:10:03.590366	\N
283	Controller 572189502	286	\N	t	2026-10-14 16:26:15.773653+05:30	2026-10-14 16:26:15.724322	2026-10-23 13:10:03.590366	\N
246	Other controller 1785631029	248	\N	t	2026-10-14 15:41:11.83778+05:30	2026-10-14 15:41:11.805606	2026-10-23 13:10:03.590366	\N
245	Controller 1785631029	247	\N	t	2026-10-14 15:41:11.838036+05:30	2026-10-14 15:41:11.805267	2026-10-23 13:10:03.590366	\N
244	Other controller 178563102	246	\N	t	2026-10-14 15:41:11.842378+05:30	2026-10-14 15:41:11.788667	2026-10-23 13:10:03.590366	\N
243	Controller 178563102	245	\N	t	2026-10-14 15:41:11.842638+05:30	2026-10-14 15:41:11.788216	2026-10-23 13:10:03.590366	\N
288	Other controller 5775058039	291	\N	t	2026-10-14 16:26:15.81705+05:30	2026-10-14 16:26:15.788737	2026-10-23 13:10:03.590366	\N
287	Controller 5775058039	290	\N	t	2026-10-14 16:26:15.817296+05:30	2026-10-14 16:26:15.788341	2026-10-23 13:10:03.590366	\N
286	Other controller 577505803	289	\N	t	2026-10-14 16:26:15.820317+05:30	2026-10-14 16:26:15.778139	2026-10-23 13:10:03.590366	\N
250	Other controller 5730982019	252	\N	t	2026-10-14 15:51:05.971484+05:30	2026-10-14 15:51:05.835585	2026-10-23 13:10:03.590366	\N
249	Controller 5730982019	251	\N	t	2026-10-14 15:51:05.972443+05:30	2026-10-14 15:51:05.835083	2026-10-23 13:10:03.590366	\N
248	Other controller 573098201	250	\N	t	2026-10-14 15:51:05.995832+05:30	2026-10-14 15:51:05.789338	2026-10-23 13:10:03.590366	\N
247	Controller 573098201	249	\N	t	2026-10-14 15:51:05.996158+05:30	2026-10-14 15:51:05.783829	2026-10-23 13:10:03.590366	\N
285	Controller 577505803	288	\N	t	2026-10-14 16:26:15.820509+05:30	2026-10-14 16:26:15.777832	2026-10-23 13:10:03.590366	\N
254	Other controller 6003831029	256	\N	t	2026-10-14 15:51:06.111505+05:30	2026-10-14 15:51:06.034875	2026-10-23 13:10:03.590366	\N
253	Controller 6003831029	255	\N	t	2026-10-14 15:51:06.112075+05:30	2026-10-14 15:51:06.034214	2026-10-23 13:10:03.590366	\N
252	Other controller 600383102	254	\N	t	2026-10-14 15:51:06.121223+05:30	2026-10-14 15:51:06.008566	2026-10-23 13:10:03.590366	\N
251	Controller 600383102	253	\N	t	2026-10-14 15:51:06.121467+05:30	2026-10-14 15:51:06.006715	2026-10-23 13:10:03.590366	\N
289	Test Controller 759767510 Updated	296	\N	t	2026-10-15 10:20:47.62746+05:30	2026-10-15 10:20:47.598173	2026-10-23 13:10:03.590366	\N
291	Test Controller 759767510 Updated	296	\N	t	2026-10-15 10:20:47.63113+05:30	2026-10-15 10:20:47.630039	2026-10-23 13:10:03.590366	\N
255	Test Controller 835770910 Updated	261	\N	t	2026-10-14 16:09:28.37666+05:30	2026-10-14 16:09:28.358825	2026-10-23 13:10:03.590366	\N
257	Test Controller 835770910 Updated	261	\N	t	2026-10-14 16:09:28.379352+05:30	2026-10-14 16:09:28.378421	2026-10-23 13:10:03.590366	\N
293	Test Controller 763209412	298	\N	t	2026-10-15 10:20:47.635396+05:30	2026-10-15 10:20:47.634029	2026-10-23 13:10:03.590366	\N
259	Test Controller 838011712	263	\N	t	2026-10-14 16:09:28.383183+05:30	2026-10-14 16:09:28.381855	2026-10-23 13:10:03.590366	\N
258	Test Controller 838011712	262	\N	t	2026-10-14 16:09:28.384146+05:30	2026-10-14 16:09:28.380893	2026-10-23 13:10:03.590366	\N
292	Test Controller 763209412	297	\N	t	2026-10-15 10:20:47.636332+05:30	2026-10-15 10:20:47.632901	2026-10-23 13:10:03.590366	\N
260	Test Controller 838520416 840D	264	\N	t	2026-10-14 16:09:28.386434+05:30	2026-10-14 16:09:28.38543	2026-10-23 13:10:03.590366	\N
294	Test Controller 763735916 840D	299	\N	t	2026-10-15 10:20:47.639613+05:30	2026-10-15 10:20:47.637604	2026-10-23 13:10:03.590366	\N
264	Other controller 8387817179	268	\N	t	2026-10-14 16:09:28.481945+05:30	2026-10-14 16:09:28.42461	2026-10-23 13:10:03.590366	\N
263	Controller 8387817179	267	\N	t	2026-10-14 16:09:28.482225+05:30	2026-10-14 16:09:28.424213	2026-10-23 13:10:03.590366	\N
262	Other controller 838781717	266	\N	t	2026-10-14 16:09:28.487827+05:30	2026-10-14 16:09:28.390436	2026-10-23 13:10:03.590366	\N
261	Controller 838781717	265	\N	t	2026-10-14 16:09:28.488112+05:30	2026-10-14 16:09:28.390119	2026-10-23 13:10:03.590366	\N
266	Other Model Controller 849088318	269	\N	t	2026-10-14 16:09:28.502673+05:30	2026-10-14 16:09:28.49248	2026-10-23 13:10:03.590366	\N
265	Model Controller 849088318	269	\N	t	2026-10-14 16:09:28.503093+05:30	2026-10-14 16:09:28.49171	2026-10-23 13:10:03.590366	\N
298	Other controller 7640435179	303	\N	t	2026-10-15 10:20:47.784785+05:30	2026-10-15 10:20:47.687424	2026-10-23 13:10:03.590366	\N
297	Controller 7640435179	302	\N	t	2026-10-15 10:20:47.785207+05:30	2026-10-15 10:20:47.687139	2026-10-23 13:10:03.590366	\N
296	Other controller 764043517	301	\N	t	2026-10-15 10:20:47.789838+05:30	2026-10-15 10:20:47.643336	2026-10-23 13:10:03.590366	\N
268	Spare Controller 850316820	270	\N	t	2026-10-14 16:09:28.51294+05:30	2026-10-14 16:09:28.504864	2026-10-23 13:10:03.590366	\N
267	Renamed Controller 850316820	270	\N	t	2026-10-14 16:09:28.513474+05:30	2026-10-14 16:09:28.504498	2026-10-23 13:10:03.590366	\N
295	Controller 764043517	300	\N	t	2026-10-15 10:20:47.790197+05:30	2026-10-15 10:20:47.643006	2026-10-23 13:10:03.590366	\N
270	Other controller 851444423	273	\N	t	2026-10-14 16:09:28.560124+05:30	2026-10-14 16:09:28.518758	2026-10-23 13:10:03.590366	\N
269	Controller 851444423	272	\N	t	2026-10-14 16:09:28.560442+05:30	2026-10-14 16:09:28.518361	2026-10-23 13:10:03.590366	\N
300	Other Model Controller 779250818	304	\N	t	2026-10-15 10:20:47.805028+05:30	2026-10-15 10:20:47.794336	2026-10-23 13:10:03.590366	\N
299	Model Controller 779250818	304	\N	t	2026-10-15 10:20:47.80545+05:30	2026-10-15 10:20:47.793713	2026-10-23 13:10:03.590366	\N
274	Other controller 8567715269	277	\N	t	2026-10-14 16:09:28.618232+05:30	2026-10-14 16:09:28.585482	2026-10-23 13:10:03.590366	\N
273	Controller 8567715269	276	\N	t	2026-10-14 16:09:28.6185+05:30	2026-10-14 16:09:28.585119	2026-10-23 13:10:03.590366	\N
272	Other controller 856771526	275	\N	t	2026-10-14 16:09:28.621738+05:30	2026-10-14 16:09:28.571321	2026-10-23 13:10:03.590366	\N
271	Controller 856771526	274	\N	t	2026-10-14 16:09:28.621925+05:30	2026-10-14 16:09:28.570986	2026-10-23 13:10:03.590366	\N
302	Spare Controller 780558820	305	\N	t	2026-10-15 10:20:47.813958+05:30	2026-10-15 10:20:47.807311	2026-10-23 13:10:03.590366	\N
301	Renamed Controller 780558820	305	\N	t	2026-10-15 10:20:47.814367+05:30	2026-10-15 10:20:47.806913	2026-10-23 13:10:03.590366	\N
278	Other controller B868524232	281	\N	t	2026-10-14 16:09:29.165198+05:30	2026-10-14 16:09:28.697682	2026-10-23 13:10:03.590366	\N
277	Controller B868524232	280	\N	t	2026-10-14 16:09:29.165492+05:30	2026-10-14 16:09:28.697401	2026-10-23 13:10:03.590366	\N
276	Other controller A868524232	279	\N	t	2026-10-14 16:09:29.170328+05:30	2026-10-14 16:09:28.68749	2026-10-23 13:10:03.590366	\N
275	Controller A868524232	278	\N	t	2026-10-14 16:09:29.170651+05:30	2026-10-14 16:09:28.687227	2026-10-23 13:10:03.590366	\N
304	Other controller 781488023	308	\N	t	2026-10-15 10:20:47.860145+05:30	2026-10-15 10:20:47.817457	2026-10-23 13:10:03.590366	\N
303	Controller 781488023	307	\N	t	2026-10-15 10:20:47.860506+05:30	2026-10-15 10:20:47.817171	2026-10-23 13:10:03.590366	\N
308	Other controller 7870395269	312	\N	t	2026-10-15 10:20:47.926478+05:30	2026-10-15 10:20:47.883719	2026-10-23 13:10:03.590366	\N
307	Controller 7870395269	311	\N	t	2026-10-15 10:20:47.926806+05:30	2026-10-15 10:20:47.883405	2026-10-23 13:10:03.590366	\N
306	Other controller 787039526	310	\N	t	2026-10-15 10:20:47.930678+05:30	2026-10-15 10:20:47.873067	2026-10-23 13:10:03.590366	\N
305	Controller 787039526	309	\N	t	2026-10-15 10:20:47.93092+05:30	2026-10-15 10:20:47.872744	2026-10-23 13:10:03.590366	\N
312	Other controller B801317832	316	\N	t	2026-10-15 10:20:48.485584+05:30	2026-10-15 10:20:48.182868	2026-10-23 13:10:03.590366	\N
311	Controller B801317832	315	\N	t	2026-10-15 10:20:48.485828+05:30	2026-10-15 10:20:48.182455	2026-10-23 13:10:03.590366	\N
310	Other controller A801317832	314	\N	t	2026-10-15 10:20:48.489908+05:30	2026-10-15 10:20:48.015045	2026-10-23 13:10:03.590366	\N
309	Controller A801317832	313	\N	t	2026-10-15 10:20:48.490114+05:30	2026-10-15 10:20:48.014803	2026-10-23 13:10:03.590366	\N
313	Test Controller 569462310 Updated	321	\N	t	2026-10-15 12:22:15.729563+05:30	2026-10-15 12:22:15.697147	2026-10-23 13:10:03.590366	\N
315	Test Controller 569462310 Updated	321	\N	t	2026-10-15 12:22:15.732842+05:30	2026-10-15 12:22:15.731742	2026-10-23 13:10:03.590366	\N
363	Controller 9339817019	369	\N	t	2026-10-15 12:45:29.517102+05:30	2026-10-15 12:45:29.426776	2026-10-23 13:10:03.590366	\N
362	Other controller 933981701	368	\N	t	2026-10-15 12:45:29.521109+05:30	2026-10-15 12:45:29.365145	2026-10-23 13:10:03.590366	\N
317	Test Controller 573385412	323	\N	t	2026-10-15 12:22:15.737647+05:30	2026-10-15 12:22:15.736149	2026-10-23 13:10:03.590366	\N
316	Test Controller 573385412	322	\N	t	2026-10-15 12:22:15.738616+05:30	2026-10-15 12:22:15.734826	2026-10-23 13:10:03.590366	\N
361	Controller 933981701	367	\N	t	2026-10-15 12:45:29.521355+05:30	2026-10-15 12:45:29.351426	2026-10-23 13:10:03.590366	\N
318	Test Controller 574025016 840D	324	\N	t	2026-10-15 12:22:15.741633+05:30	2026-10-15 12:22:15.740612	2026-10-23 13:10:03.590366	\N
366	Other Model Controller 953600103	371	\N	t	2026-10-15 12:45:29.552706+05:30	2026-10-15 12:45:29.538341	2026-10-23 13:10:03.590366	\N
365	Model Controller 953600103	371	\N	t	2026-10-15 12:45:29.553155+05:30	2026-10-15 12:45:29.537527	2026-10-23 13:10:03.590366	\N
322	Other controller 5742727179	328	\N	t	2026-10-15 12:22:15.900546+05:30	2026-10-15 12:22:15.824213	2026-10-23 13:10:03.590366	\N
321	Controller 5742727179	327	\N	t	2026-10-15 12:22:15.900859+05:30	2026-10-15 12:22:15.823918	2026-10-23 13:10:03.590366	\N
320	Other controller 574272717	326	\N	t	2026-10-15 12:22:15.904845+05:30	2026-10-15 12:22:15.747434	2026-10-23 13:10:03.590366	\N
319	Controller 574272717	325	\N	t	2026-10-15 12:22:15.905095+05:30	2026-10-15 12:22:15.74677	2026-10-23 13:10:03.590366	\N
324	Other Model Controller 592472619	329	\N	t	2026-10-15 12:22:15.936672+05:30	2026-10-15 12:22:15.926392	2026-10-23 13:10:03.590366	\N
364	Other controller 9339817019	370	\N	t	2026-10-15 12:45:29.516685+05:30	2026-10-15 12:45:29.427121	2026-10-23 13:10:03.590366	\N
323	Model Controller 592472619	329	\N	t	2026-10-15 12:22:15.938015+05:30	2026-10-15 12:22:15.925866	2026-10-23 13:10:03.590366	\N
368	Spare Controller 955381305	372	\N	t	2026-10-15 12:45:29.562496+05:30	2026-10-15 12:45:29.555809	2026-10-23 13:10:03.590366	\N
367	Renamed Controller 955381305	372	\N	t	2026-10-15 12:45:29.562987+05:30	2026-10-15 12:45:29.555145	2026-10-23 13:10:03.590366	\N
326	Spare Controller 593848321	330	\N	t	2026-10-15 12:22:15.946159+05:30	2026-10-15 12:22:15.939779	2026-10-23 13:10:03.590366	\N
325	Renamed Controller 593848321	330	\N	t	2026-10-15 12:22:15.946638+05:30	2026-10-15 12:22:15.939381	2026-10-23 13:10:03.590366	\N
328	Other controller 594722624	333	\N	t	2026-10-15 12:22:15.99514+05:30	2026-10-15 12:22:15.950056	2026-10-23 13:10:03.590366	\N
327	Controller 594722624	332	\N	t	2026-10-15 12:22:15.995548+05:30	2026-10-15 12:22:15.949762	2026-10-23 13:10:03.590366	\N
370	Other controller 956490108	375	\N	t	2026-10-15 12:45:29.612236+05:30	2026-10-15 12:45:29.567521	2026-10-23 13:10:03.590366	\N
369	Controller 956490108	374	\N	t	2026-10-15 12:45:29.612514+05:30	2026-10-15 12:45:29.567267	2026-10-23 13:10:03.590366	\N
332	Other controller 6005302279	337	\N	t	2026-10-15 12:22:16.064702+05:30	2026-10-15 12:22:16.018357	2026-10-23 13:10:03.590366	\N
331	Controller 6005302279	336	\N	t	2026-10-15 12:22:16.064992+05:30	2026-10-15 12:22:16.018062	2026-10-23 13:10:03.590366	\N
330	Other controller 600530227	335	\N	t	2026-10-15 12:22:16.069993+05:30	2026-10-15 12:22:16.008108	2026-10-23 13:10:03.590366	\N
329	Controller 600530227	334	\N	t	2026-10-15 12:22:16.070282+05:30	2026-10-15 12:22:16.007789	2026-10-23 13:10:03.590366	\N
374	Other controller 9615119099	379	\N	t	2026-10-15 12:45:29.65626+05:30	2026-10-15 12:45:29.626705	2026-10-23 13:10:03.590366	\N
373	Controller 9615119099	378	\N	t	2026-10-15 12:45:29.656481+05:30	2026-10-15 12:45:29.6264	2026-10-23 13:10:03.590366	\N
336	Other controller B613948633	341	\N	t	2026-10-15 12:22:16.456208+05:30	2026-10-15 12:22:16.150353	2026-10-23 13:10:03.590366	\N
335	Controller B613948633	340	\N	t	2026-10-15 12:22:16.456533+05:30	2026-10-15 12:22:16.150053	2026-10-23 13:10:03.590366	\N
334	Other controller A613948633	339	\N	t	2026-10-15 12:22:16.460512+05:30	2026-10-15 12:22:16.142024	2026-10-23 13:10:03.590366	\N
333	Controller A613948633	338	\N	t	2026-10-15 12:22:16.460836+05:30	2026-10-15 12:22:16.141785	2026-10-23 13:10:03.590366	\N
372	Other controller 961511909	377	\N	t	2026-10-15 12:45:29.659944+05:30	2026-10-15 12:45:29.617485	2026-10-23 13:10:03.590366	\N
371	Controller 961511909	376	\N	t	2026-10-15 12:45:29.660173+05:30	2026-10-15 12:45:29.617231	2026-10-23 13:10:03.590366	\N
337	Test Controller 681402310 Updated	346	\N	t	2026-10-15 12:22:26.831449+05:30	2026-10-15 12:22:26.814764	2026-10-23 13:10:03.590366	\N
339	Test Controller 681402310 Updated	346	\N	t	2026-10-15 12:22:26.834242+05:30	2026-10-15 12:22:26.833277	2026-10-23 13:10:03.590366	\N
341	Test Controller 683487912	348	\N	t	2026-10-15 12:22:26.83807+05:30	2026-10-15 12:22:26.836889	2026-10-23 13:10:03.590366	\N
340	Test Controller 683487912	347	\N	t	2026-10-15 12:22:26.838833+05:30	2026-10-15 12:22:26.835841	2026-10-23 13:10:03.590366	\N
378	Other controller 9500979019	383	\N	t	2026-10-15 12:45:39.634667+05:30	2026-10-15 12:45:39.550052	2026-10-23 13:10:03.590366	\N
342	Test Controller 683950316 840D	349	\N	t	2026-10-15 12:22:26.841049+05:30	2026-10-15 12:22:26.840205	2026-10-23 13:10:03.590366	\N
377	Controller 9500979019	382	\N	t	2026-10-15 12:45:39.635051+05:30	2026-10-15 12:45:39.549695	2026-10-23 13:10:03.590366	\N
376	Other controller 950097901	381	\N	t	2026-10-15 12:45:39.64102+05:30	2026-10-15 12:45:39.514432	2026-10-23 13:10:03.590366	\N
375	Controller 950097901	380	\N	t	2026-10-15 12:45:39.641316+05:30	2026-10-15 12:45:39.510999	2026-10-23 13:10:03.590366	\N
346	Other controller 6850317179	353	\N	t	2026-10-15 12:22:26.943337+05:30	2026-10-15 12:22:26.87912	2026-10-23 13:10:03.590366	\N
345	Controller 6850317179	352	\N	t	2026-10-15 12:22:26.943696+05:30	2026-10-15 12:22:26.878757	2026-10-23 13:10:03.590366	\N
344	Other controller 685031717	351	\N	t	2026-10-15 12:22:26.958068+05:30	2026-10-15 12:22:26.854021	2026-10-23 13:10:03.590366	\N
343	Controller 685031717	350	\N	t	2026-10-15 12:22:26.958412+05:30	2026-10-15 12:22:26.853549	2026-10-23 13:10:03.590366	\N
380	Other Model Controller 965773003	384	\N	t	2026-10-15 12:45:39.675811+05:30	2026-10-15 12:45:39.660725	2026-10-23 13:10:03.590366	\N
348	Other Model Controller 700032119	354	\N	t	2026-10-15 12:22:27.015861+05:30	2026-10-15 12:22:27.002447	2026-10-23 13:10:03.590366	\N
347	Model Controller 700032119	354	\N	t	2026-10-15 12:22:27.016362+05:30	2026-10-15 12:22:27.001649	2026-10-23 13:10:03.590366	\N
379	Model Controller 965773003	384	\N	t	2026-10-15 12:45:39.6765+05:30	2026-10-15 12:45:39.659215	2026-10-23 13:10:03.590366	\N
350	Spare Controller 701650721	355	\N	t	2026-10-15 12:22:27.024308+05:30	2026-10-15 12:22:27.01845	2026-10-23 13:10:03.590366	\N
349	Renamed Controller 701650721	355	\N	t	2026-10-15 12:22:27.024856+05:30	2026-10-15 12:22:27.018033	2026-10-23 13:10:03.590366	\N
382	Spare Controller 967780505	385	\N	t	2026-10-15 12:45:39.690839+05:30	2026-10-15 12:45:39.680904	2026-10-23 13:10:03.590366	\N
352	Other controller 702718024	358	\N	t	2026-10-15 12:22:27.082113+05:30	2026-10-15 12:22:27.030517	2026-10-23 13:10:03.590366	\N
351	Controller 702718024	357	\N	t	2026-10-15 12:22:27.082529+05:30	2026-10-15 12:22:27.029834	2026-10-23 13:10:03.590366	\N
381	Renamed Controller 967780505	385	\N	t	2026-10-15 12:45:39.691463+05:30	2026-10-15 12:45:39.679876	2026-10-23 13:10:03.590366	\N
384	Other controller 969307208	388	\N	t	2026-10-15 12:45:39.74931+05:30	2026-10-15 12:45:39.6961	2026-10-23 13:10:03.590366	\N
356	Other controller 7093317279	362	\N	t	2026-10-15 12:22:27.175554+05:30	2026-10-15 12:22:27.12116	2026-10-23 13:10:03.590366	\N
355	Controller 7093317279	361	\N	t	2026-10-15 12:22:27.175769+05:30	2026-10-15 12:22:27.120742	2026-10-23 13:10:03.590366	\N
354	Other controller 709331727	360	\N	t	2026-10-15 12:22:27.187706+05:30	2026-10-15 12:22:27.095933	2026-10-23 13:10:03.590366	\N
353	Controller 709331727	359	\N	t	2026-10-15 12:22:27.188009+05:30	2026-10-15 12:22:27.095666	2026-10-23 13:10:03.590366	\N
383	Controller 969307208	387	\N	t	2026-10-15 12:45:39.749609+05:30	2026-10-15 12:45:39.69577	2026-10-23 13:10:03.590366	\N
360	Other controller B725678733	366	\N	t	2026-10-15 12:22:27.592177+05:30	2026-10-15 12:22:27.268758	2026-10-23 13:10:03.590366	\N
359	Controller B725678733	365	\N	t	2026-10-15 12:22:27.59253+05:30	2026-10-15 12:22:27.268219	2026-10-23 13:10:03.590366	\N
358	Other controller A725678733	364	\N	t	2026-10-15 12:22:27.612525+05:30	2026-10-15 12:22:27.259243	2026-10-23 13:10:03.590366	\N
357	Controller A725678733	363	\N	t	2026-10-15 12:22:27.612872+05:30	2026-10-15 12:22:27.258978	2026-10-23 13:10:03.590366	\N
388	Other controller 9751276099	392	\N	t	2026-10-15 12:45:39.803574+05:30	2026-10-15 12:45:39.764146	2026-10-23 13:10:03.590366	\N
387	Controller 9751276099	391	\N	t	2026-10-15 12:45:39.803778+05:30	2026-10-15 12:45:39.763922	2026-10-23 13:10:03.590366	\N
386	Other controller 975127609	390	\N	t	2026-10-15 12:45:39.806748+05:30	2026-10-15 12:45:39.753609	2026-10-23 13:10:03.590366	\N
385	Controller 975127609	389	\N	t	2026-10-15 12:45:39.806989+05:30	2026-10-15 12:45:39.753397	2026-10-23 13:10:03.590366	\N
389	Test Controller 526526810 Updated	397	\N	t	2026-10-15 12:46:25.291131+05:30	2026-10-15 12:46:25.266027	2026-10-23 13:10:03.590366	\N
391	Test Controller 526526810 Updated	397	\N	t	2026-10-15 12:46:25.295549+05:30	2026-10-15 12:46:25.293967	2026-10-23 13:10:03.590366	\N
393	Test Controller 529707312	399	\N	t	2026-10-15 12:46:25.303639+05:30	2026-10-15 12:46:25.301434	2026-10-23 13:10:03.590366	\N
392	Test Controller 529707312	398	\N	t	2026-10-15 12:46:25.304881+05:30	2026-10-15 12:46:25.298785	2026-10-23 13:10:03.590366	\N
394	Test Controller 530649116 840D	400	\N	t	2026-10-15 12:46:25.310706+05:30	2026-10-15 12:46:25.30687	2026-10-23 13:10:03.590366	\N
459	Controller 4136728017	465	\N	t	2026-10-15 14:47:24.301045+05:30	2026-10-15 14:47:24.289293	2026-10-23 13:10:03.590366	\N
458	Other controller 413672801	464	\N	t	2026-10-15 14:47:24.310043+05:30	2026-10-15 14:47:24.151302	2026-10-23 13:10:03.590366	\N
457	Controller 413672801	463	\N	t	2026-10-15 14:47:24.310297+05:30	2026-10-15 14:47:24.148181	2026-10-23 13:10:03.590366	\N
398	Other controller 5312311179	404	\N	t	2026-10-15 12:46:25.438223+05:30	2026-10-15 12:46:25.363872	2026-10-23 13:10:03.590366	\N
397	Controller 5312311179	403	\N	t	2026-10-15 12:46:25.438702+05:30	2026-10-15 12:46:25.363254	2026-10-23 13:10:03.590366	\N
396	Other controller 531231117	402	\N	t	2026-10-15 12:46:25.443628+05:30	2026-10-15 12:46:25.315689	2026-10-23 13:10:03.590366	\N
395	Controller 531231117	401	\N	t	2026-10-15 12:46:25.444041+05:30	2026-10-15 12:46:25.315166	2026-10-23 13:10:03.590366	\N
400	Other Model Controller 546648519	405	\N	t	2026-10-15 12:46:25.484119+05:30	2026-10-15 12:46:25.468214	2026-10-23 13:10:03.590366	\N
399	Model Controller 546648519	405	\N	t	2026-10-15 12:46:25.484965+05:30	2026-10-15 12:46:25.467411	2026-10-23 13:10:03.590366	\N
402	Spare Controller 548655221	406	\N	t	2026-10-15 12:46:25.498976+05:30	2026-10-15 12:46:25.491413	2026-10-23 13:10:03.590366	\N
401	Renamed Controller 548655221	406	\N	t	2026-10-15 12:46:25.499454+05:30	2026-10-15 12:46:25.490502	2026-10-23 13:10:03.590366	\N
404	Other controller 550013024	409	\N	t	2026-10-15 12:46:25.547147+05:30	2026-10-15 12:46:25.502577	2026-10-23 13:10:03.590366	\N
403	Controller 550013024	408	\N	t	2026-10-15 12:46:25.547611+05:30	2026-10-15 12:46:25.502318	2026-10-23 13:10:03.590366	\N
408	Other controller 5556877279	413	\N	t	2026-10-15 12:46:25.602815+05:30	2026-10-15 12:46:25.570825	2026-10-23 13:10:03.590366	\N
407	Controller 5556877279	412	\N	t	2026-10-15 12:46:25.603104+05:30	2026-10-15 12:46:25.570519	2026-10-23 13:10:03.590366	\N
153	Test Controller 5454610 Updated	159	\N	t	2026-10-14 11:57:30.082354+05:30	2026-10-14 11:57:30.055559	2026-10-23 13:10:03.590366	\N
155	Test Controller 5454610 Updated	159	\N	t	2026-10-14 11:57:30.08525+05:30	2026-10-14 11:57:30.084128	2026-10-23 13:10:03.590366	\N
206	Other controller 3279490019	211	\N	t	2026-10-14 12:55:13.595953+05:30	2026-10-14 12:55:13.491441	2026-10-23 13:10:03.590366	\N
205	Controller 3279490019	210	\N	t	2026-10-14 12:55:13.596392+05:30	2026-10-14 12:55:13.490885	2026-10-23 13:10:03.590366	\N
157	Test Controller 8623712	161	\N	t	2026-10-14 11:57:30.091094+05:30	2026-10-14 11:57:30.089691	2026-10-23 13:10:03.590366	\N
156	Test Controller 8623712	160	\N	t	2026-10-14 11:57:30.091889+05:30	2026-10-14 11:57:30.087128	2026-10-23 13:10:03.590366	\N
204	Other controller 327949001	209	\N	t	2026-10-14 12:55:13.60234+05:30	2026-10-14 12:55:13.339233	2026-10-23 13:10:03.590366	\N
158	Test Controller 9282916 840D	162	\N	t	2026-10-14 11:57:30.09419+05:30	2026-10-14 11:57:30.093202	2026-10-23 13:10:03.590366	\N
203	Controller 327949001	208	\N	t	2026-10-14 12:55:13.602632+05:30	2026-10-14 12:55:13.313781	2026-10-23 13:10:03.590366	\N
152	SIEMENS - 1	64	\N	f	\N	2026-10-14 10:36:46.657914	2026-10-23 13:00:21.952905	2
160	Other Model Controller 9539817	163	\N	t	2026-10-14 11:57:30.119895+05:30	2026-10-14 11:57:30.097054	2026-10-23 13:10:03.590366	\N
159	Model Controller 9539817	163	\N	t	2026-10-14 11:57:30.120415+05:30	2026-10-14 11:57:30.096336	2026-10-23 13:10:03.590366	\N
460	Other controller 4136728017	466	\N	t	2026-10-15 14:47:24.300693+05:30	2026-10-15 14:47:24.289624	2026-10-23 13:10:03.590366	\N
406	Other controller 555687727	411	\N	t	2026-10-15 12:46:25.606483+05:30	2026-10-15 12:46:25.559304	2026-10-23 13:10:03.590366	\N
405	Controller 555687727	410	\N	t	2026-10-15 12:46:25.606689+05:30	2026-10-15 12:46:25.558983	2026-10-23 13:10:03.590366	\N
412	Other controller B568759833	417	\N	t	2026-10-15 12:46:26.008431+05:30	2026-10-15 12:46:25.70123	2026-10-23 13:10:03.590366	\N
411	Controller B568759833	416	\N	t	2026-10-15 12:46:26.008661+05:30	2026-10-15 12:46:25.700912	2026-10-23 13:10:03.590366	\N
410	Other controller A568759833	415	\N	t	2026-10-15 12:46:26.013137+05:30	2026-10-15 12:46:25.690229	2026-10-23 13:10:03.590366	\N
451	Controller 3364423287	457	\N	t	2026-10-15 14:47:13.430083+05:30	2026-10-15 14:47:13.422349	2026-10-23 13:10:03.590366	\N
450	Other controller 336442328	456	\N	t	2026-10-15 14:47:13.436702+05:30	2026-10-15 14:47:13.367134	2026-10-23 13:10:03.590366	\N
449	Controller 336442328	455	\N	t	2026-10-15 14:47:13.436941+05:30	2026-10-15 14:47:13.366906	2026-10-23 13:10:03.590366	\N
456	Other controller B349158634	462	\N	t	2026-10-15 14:47:13.812059+05:30	2026-10-15 14:47:13.502213	2026-10-23 13:10:03.590366	\N
455	Controller B349158634	461	\N	t	2026-10-15 14:47:13.812324+05:30	2026-10-15 14:47:13.501961	2026-10-23 13:10:03.590366	\N
454	Other controller A349158634	460	\N	t	2026-10-15 14:47:13.816753+05:30	2026-10-15 14:47:13.494302	2026-10-23 13:10:03.590366	\N
453	Controller A349158634	459	\N	t	2026-10-15 14:47:13.817041+05:30	2026-10-15 14:47:13.49407	2026-10-23 13:10:03.590366	\N
461	Test Controller 860448110 Updated	471	\N	t	2026-10-26 11:18:49.340309+05:30	2026-10-26 11:18:48.605545	2026-10-26 11:18:49.340309	\N
463	Test Controller 860448110 Updated	471	\N	t	2026-10-26 11:18:49.344669+05:30	2026-10-26 11:18:49.342899	2026-10-26 11:18:49.344669	\N
465	Test Controller 934637712	473	\N	t	2026-10-26 11:18:49.352196+05:30	2026-10-26 11:18:49.349929	2026-10-26 11:18:49.352196	\N
464	Test Controller 934637712	472	\N	t	2026-10-26 11:18:49.353548+05:30	2026-10-26 11:18:49.347724	2026-10-26 11:18:49.353548	\N
466	Test Controller 935448216 840D	474	\N	t	2026-10-26 11:18:49.356412+05:30	2026-10-26 11:18:49.355263	2026-10-26 11:18:49.356412	\N
470	Other controller 9357578179	478	\N	t	2026-10-26 11:18:53.050924+05:30	2026-10-26 11:18:51.539826	2026-10-26 11:18:53.050924	\N
469	Controller 9357578179	477	\N	t	2026-10-26 11:18:53.051357+05:30	2026-10-26 11:18:51.538906	2026-10-26 11:18:53.051357	\N
468	Other controller 935757817	476	\N	t	2026-10-26 11:18:53.065744+05:30	2026-10-26 11:18:49.405267	2026-10-26 11:18:53.065744	\N
467	Controller 935757817	475	\N	t	2026-10-26 11:18:53.066291+05:30	2026-10-26 11:18:49.391742	2026-10-26 11:18:53.066291	\N
472	Other Model Controller 331818519	479	\N	t	2026-10-26 11:18:53.345967+05:30	2026-10-26 11:18:53.321536	2026-10-26 11:18:53.345967	\N
471	Model Controller 331818519	479	\N	t	2026-10-26 11:18:53.34665+05:30	2026-10-26 11:18:53.319971	2026-10-26 11:18:53.34665	\N
474	Spare Controller 334714621	480	\N	t	2026-10-26 11:18:53.393002+05:30	2026-10-26 11:18:53.350672	2026-10-26 11:18:53.393002	\N
473	Renamed Controller 334714621	480	\N	t	2026-10-26 11:18:53.39365+05:30	2026-10-26 11:18:53.350071	2026-10-26 11:18:53.39365	\N
476	Other controller 339451324	483	\N	t	2026-10-26 11:18:53.598805+05:30	2026-10-26 11:18:53.397588	2026-10-26 11:18:53.598805	\N
475	Controller 339451324	482	\N	t	2026-10-26 11:18:53.599312+05:30	2026-10-26 11:18:53.397082	2026-10-26 11:18:53.599312	\N
480	Other controller 3642381279	487	\N	t	2026-10-26 11:18:53.743735+05:30	2026-10-26 11:18:53.662895	2026-10-26 11:18:53.743735	\N
479	Controller 3642381279	486	\N	t	2026-10-26 11:18:53.744043+05:30	2026-10-26 11:18:53.662517	2026-10-26 11:18:53.744043	\N
478	Other controller 364238127	485	\N	t	2026-10-26 11:18:53.771052+05:30	2026-10-26 11:18:53.645605	2026-10-26 11:18:53.771052	\N
477	Controller 364238127	484	\N	t	2026-10-26 11:18:53.771503+05:30	2026-10-26 11:18:53.645238	2026-10-26 11:18:53.771503	\N
484	Other controller 3773809287	491	\N	t	2026-10-26 11:18:54.345011+05:30	2026-10-26 11:18:54.327526	2026-10-26 11:18:54.345011	\N
483	Controller 3773809287	490	\N	t	2026-10-26 11:18:54.345304+05:30	2026-10-26 11:18:54.327239	2026-10-26 11:18:54.345304	\N
482	Other controller 377380928	489	\N	t	2026-10-26 11:18:54.356521+05:30	2026-10-26 11:18:53.777021	2026-10-26 11:18:54.356521	\N
481	Controller 377380928	488	\N	t	2026-10-26 11:18:54.356785+05:30	2026-10-26 11:18:53.776611	2026-10-26 11:18:54.356785	\N
488	Other controller B464171434	495	\N	t	2026-10-26 11:18:55.33737+05:30	2026-10-26 11:18:54.663968	2026-10-26 11:18:55.33737	\N
487	Controller B464171434	494	\N	t	2026-10-26 11:18:55.337972+05:30	2026-10-26 11:18:54.663562	2026-10-26 11:18:55.337972	\N
486	Other controller A464171434	493	\N	t	2026-10-26 11:18:55.345254+05:30	2026-10-26 11:18:54.648976	2026-10-26 11:18:55.345254	\N
485	Controller A464171434	492	\N	t	2026-10-26 11:18:55.345594+05:30	2026-10-26 11:18:54.6483	2026-10-26 11:18:55.345594	\N
489	Test Controller 755608010 Updated	500	\N	t	2026-10-26 11:19:07.576641+05:30	2026-10-26 11:19:07.557168	2026-10-26 11:19:07.576641	\N
491	Test Controller 755608010 Updated	500	\N	t	2026-10-26 11:19:07.580119+05:30	2026-10-26 11:19:07.578762	2026-10-26 11:19:07.580119	\N
493	Test Controller 758115812	502	\N	t	2026-10-26 11:19:07.584872+05:30	2026-10-26 11:19:07.583405	2026-10-26 11:19:07.584872	\N
492	Test Controller 758115812	501	\N	t	2026-10-26 11:19:07.585771+05:30	2026-10-26 11:19:07.582179	2026-10-26 11:19:07.585771	\N
494	Test Controller 758648816 840D	503	\N	t	2026-10-26 11:19:07.588084+05:30	2026-10-26 11:19:07.58701	2026-10-26 11:19:07.588084	\N
498	Other controller 7589203179	507	\N	t	2026-10-26 11:19:07.689426+05:30	2026-10-26 11:19:07.62496	2026-10-26 11:19:07.689426	\N
497	Controller 7589203179	506	\N	t	2026-10-26 11:19:07.689762+05:30	2026-10-26 11:19:07.62457	2026-10-26 11:19:07.689762	\N
496	Other controller 758920317	505	\N	t	2026-10-26 11:19:07.694111+05:30	2026-10-26 11:19:07.592543	2026-10-26 11:19:07.694111	\N
495	Controller 758920317	504	\N	t	2026-10-26 11:19:07.694427+05:30	2026-10-26 11:19:07.59207	2026-10-26 11:19:07.694427	\N
500	Other Model Controller 771673519	508	\N	t	2026-10-26 11:19:07.73144+05:30	2026-10-26 11:19:07.718196	2026-10-26 11:19:07.73144	\N
499	Model Controller 771673519	508	\N	t	2026-10-26 11:19:07.73202+05:30	2026-10-26 11:19:07.71744	2026-10-26 11:19:07.73202	\N
502	Spare Controller 773255521	509	\N	t	2026-10-26 11:19:07.740545+05:30	2026-10-26 11:19:07.733964	2026-10-26 11:19:07.740545	\N
501	Renamed Controller 773255521	509	\N	t	2026-10-26 11:19:07.741064+05:30	2026-10-26 11:19:07.733567	2026-10-26 11:19:07.741064	\N
504	Other controller 774162324	512	\N	t	2026-10-26 11:19:07.794011+05:30	2026-10-26 11:19:07.744094	2026-10-26 11:19:07.794011	\N
503	Controller 774162324	511	\N	t	2026-10-26 11:19:07.794412+05:30	2026-10-26 11:19:07.743805	2026-10-26 11:19:07.794412	\N
508	Other controller 7803718279	516	\N	t	2026-10-26 11:19:07.849492+05:30	2026-10-26 11:19:07.816455	2026-10-26 11:19:07.849492	\N
507	Controller 7803718279	515	\N	t	2026-10-26 11:19:07.849746+05:30	2026-10-26 11:19:07.816145	2026-10-26 11:19:07.849746	\N
506	Other controller 780371827	514	\N	t	2026-10-26 11:19:07.857983+05:30	2026-10-26 11:19:07.806315	2026-10-26 11:19:07.857983	\N
505	Controller 780371827	513	\N	t	2026-10-26 11:19:07.858311+05:30	2026-10-26 11:19:07.806047	2026-10-26 11:19:07.858311	\N
512	Other controller 7860508287	520	\N	t	2026-10-26 11:19:07.930628+05:30	2026-10-26 11:19:07.920888	2026-10-26 11:19:07.930628	\N
511	Controller 7860508287	519	\N	t	2026-10-26 11:19:07.930917+05:30	2026-10-26 11:19:07.920633	2026-10-26 11:19:07.930917	\N
510	Other controller 786050828	518	\N	t	2026-10-26 11:19:07.938348+05:30	2026-10-26 11:19:07.863162	2026-10-26 11:19:07.938348	\N
509	Controller 786050828	517	\N	t	2026-10-26 11:19:07.938646+05:30	2026-10-26 11:19:07.862795	2026-10-26 11:19:07.938646	\N
516	Other controller B799598534	524	\N	t	2026-10-26 11:19:08.306001+05:30	2026-10-26 11:19:08.008713	2026-10-26 11:19:08.306001	\N
515	Controller B799598534	523	\N	t	2026-10-26 11:19:08.30636+05:30	2026-10-26 11:19:08.008387	2026-10-26 11:19:08.30636	\N
514	Other controller A799598534	522	\N	t	2026-10-26 11:19:08.314218+05:30	2026-10-26 11:19:07.998566	2026-10-26 11:19:08.314218	\N
513	Controller A799598534	521	\N	t	2026-10-26 11:19:08.314533+05:30	2026-10-26 11:19:07.998301	2026-10-26 11:19:08.314533	\N
517	Test Controller 474875210 Updated	529	\N	t	2026-10-26 11:19:14.767271+05:30	2026-10-26 11:19:14.74958	2026-10-26 11:19:14.767271	\N
519	Test Controller 474875210 Updated	529	\N	t	2026-10-26 11:19:14.770874+05:30	2026-10-26 11:19:14.769491	2026-10-26 11:19:14.770874	\N
521	Test Controller 477186812	531	\N	t	2026-10-26 11:19:14.775783+05:30	2026-10-26 11:19:14.774253	2026-10-26 11:19:14.775783	\N
520	Test Controller 477186812	530	\N	t	2026-10-26 11:19:14.776794+05:30	2026-10-26 11:19:14.772978	2026-10-26 11:19:14.776794	\N
522	Test Controller 477766216 840D	532	\N	t	2026-10-26 11:19:14.779299+05:30	2026-10-26 11:19:14.778287	2026-10-26 11:19:14.779299	\N
526	Other controller 4781290179	536	\N	t	2026-10-26 11:19:14.874996+05:30	2026-10-26 11:19:14.813038	2026-10-26 11:19:14.874996	\N
525	Controller 4781290179	535	\N	t	2026-10-26 11:19:14.875396+05:30	2026-10-26 11:19:14.812612	2026-10-26 11:19:14.875396	\N
524	Other controller 478129017	534	\N	t	2026-10-26 11:19:14.88033+05:30	2026-10-26 11:19:14.784532	2026-10-26 11:19:14.88033	\N
523	Controller 478129017	533	\N	t	2026-10-26 11:19:14.880657+05:30	2026-10-26 11:19:14.784112	2026-10-26 11:19:14.880657	\N
528	Other Model Controller 490041319	537	\N	t	2026-10-26 11:19:14.914185+05:30	2026-10-26 11:19:14.901965	2026-10-26 11:19:14.914185	\N
527	Model Controller 490041319	537	\N	t	2026-10-26 11:19:14.914653+05:30	2026-10-26 11:19:14.901304	2026-10-26 11:19:14.914653	\N
530	Spare Controller 491490721	538	\N	t	2026-10-26 11:19:14.92569+05:30	2026-10-26 11:19:14.918774	2026-10-26 11:19:14.92569	\N
529	Renamed Controller 491490721	538	\N	t	2026-10-26 11:19:14.926135+05:30	2026-10-26 11:19:14.916419	2026-10-26 11:19:14.926135	\N
532	Other controller 492645124	541	\N	t	2026-10-26 11:19:14.977715+05:30	2026-10-26 11:19:14.929103	2026-10-26 11:19:14.977715	\N
531	Controller 492645124	540	\N	t	2026-10-26 11:19:14.978106+05:30	2026-10-26 11:19:14.928764	2026-10-26 11:19:14.978106	\N
536	Other controller 4988501279	545	\N	t	2026-10-26 11:19:15.036335+05:30	2026-10-26 11:19:15.00176	2026-10-26 11:19:15.036335	\N
535	Controller 4988501279	544	\N	t	2026-10-26 11:19:15.03661+05:30	2026-10-26 11:19:15.001434	2026-10-26 11:19:15.03661	\N
534	Other controller 498850127	543	\N	t	2026-10-26 11:19:15.040807+05:30	2026-10-26 11:19:14.991409	2026-10-26 11:19:15.040807	\N
533	Controller 498850127	542	\N	t	2026-10-26 11:19:15.041021+05:30	2026-10-26 11:19:14.991069	2026-10-26 11:19:15.041021	\N
540	Other controller 5043304287	549	\N	t	2026-10-26 11:19:15.110097+05:30	2026-10-26 11:19:15.102196	2026-10-26 11:19:15.110097	\N
539	Controller 5043304287	548	\N	t	2026-10-26 11:19:15.1103+05:30	2026-10-26 11:19:15.101912	2026-10-26 11:19:15.1103	\N
538	Other controller 504330428	547	\N	t	2026-10-26 11:19:15.119609+05:30	2026-10-26 11:19:15.045633	2026-10-26 11:19:15.119609	\N
537	Controller 504330428	546	\N	t	2026-10-26 11:19:15.119864+05:30	2026-10-26 11:19:15.045309	2026-10-26 11:19:15.119864	\N
544	Other controller B517270534	553	\N	t	2026-10-26 11:19:15.48083+05:30	2026-10-26 11:19:15.182009	2026-10-26 11:19:15.48083	\N
543	Controller B517270534	552	\N	t	2026-10-26 11:19:15.481233+05:30	2026-10-26 11:19:15.181736	2026-10-26 11:19:15.481233	\N
542	Other controller A517270534	551	\N	t	2026-10-26 11:19:15.48533+05:30	2026-10-26 11:19:15.174964	2026-10-26 11:19:15.48533	\N
541	Controller A517270534	550	\N	t	2026-10-26 11:19:15.485534+05:30	2026-10-26 11:19:15.174745	2026-10-26 11:19:15.485534	\N
409	Controller A568759833	414	\N	t	2026-10-15 12:46:26.013433+05:30	2026-10-15 12:46:25.689836	2026-10-23 13:10:03.590366	\N
416	Other controller 420500019	421	\N	t	2026-10-15 14:46:20.74756+05:30	2026-10-15 14:46:20.649375	2026-10-23 13:10:03.590366	\N
415	Controller 420500019	420	\N	t	2026-10-15 14:46:20.74803+05:30	2026-10-15 14:46:20.648988	2026-10-23 13:10:03.590366	\N
414	Other controller 42050001	419	\N	t	2026-10-15 14:46:20.753951+05:30	2026-10-15 14:46:20.516897	2026-10-23 13:10:03.590366	\N
413	Controller 42050001	418	\N	t	2026-10-15 14:46:20.754222+05:30	2026-10-15 14:46:20.504312	2026-10-23 13:10:03.590366	\N
420	Other controller 756810027	425	\N	t	2026-10-15 14:46:20.951775+05:30	2026-10-15 14:46:20.918074	2026-10-23 13:10:03.590366	\N
419	Controller 756810027	424	\N	t	2026-10-15 14:46:20.953791+05:30	2026-10-15 14:46:20.917524	2026-10-23 13:10:03.590366	\N
418	Other controller 75681002	423	\N	t	2026-10-15 14:46:20.969178+05:30	2026-10-15 14:46:20.759942	2026-10-23 13:10:03.590366	\N
417	Controller 75681002	422	\N	t	2026-10-15 14:46:20.969398+05:30	2026-10-15 14:46:20.759555	2026-10-23 13:10:03.590366	\N
424	Other controller 8082561019	429	\N	t	2026-10-15 14:46:28.220894+05:30	2026-10-15 14:46:28.164672	2026-10-23 13:10:03.590366	\N
423	Controller 8082561019	428	\N	t	2026-10-15 14:46:28.221245+05:30	2026-10-15 14:46:28.164321	2026-10-23 13:10:03.590366	\N
422	Other controller 808256101	427	\N	t	2026-10-15 14:46:28.226556+05:30	2026-10-15 14:46:28.097782	2026-10-23 13:10:03.590366	\N
421	Controller 808256101	426	\N	t	2026-10-15 14:46:28.226916+05:30	2026-10-15 14:46:28.094233	2026-10-23 13:10:03.590366	\N
428	Other controller 8230418027	433	\N	t	2026-10-15 14:46:28.303236+05:30	2026-10-15 14:46:28.294569	2026-10-23 13:10:03.590366	\N
427	Controller 8230418027	432	\N	t	2026-10-15 14:46:28.303487+05:30	2026-10-15 14:46:28.294285	2026-10-23 13:10:03.590366	\N
426	Other controller 823041802	431	\N	t	2026-10-15 14:46:28.311029+05:30	2026-10-15 14:46:28.233511	2026-10-23 13:10:03.590366	\N
425	Controller 823041802	430	\N	t	2026-10-15 14:46:28.311307+05:30	2026-10-15 14:46:28.233142	2026-10-23 13:10:03.590366	\N
429	Test Controller 307552710 Updated	438	\N	t	2026-10-15 14:47:13.095754+05:30	2026-10-15 14:47:13.076603	2026-10-23 13:10:03.590366	\N
431	Test Controller 307552710 Updated	438	\N	t	2026-10-15 14:47:13.098988+05:30	2026-10-15 14:47:13.097829	2026-10-23 13:10:03.590366	\N
433	Test Controller 309977912	440	\N	t	2026-10-15 14:47:13.103835+05:30	2026-10-15 14:47:13.102257	2026-10-23 13:10:03.590366	\N
432	Test Controller 309977912	439	\N	t	2026-10-15 14:47:13.104865+05:30	2026-10-15 14:47:13.100909	2026-10-23 13:10:03.590366	\N
434	Test Controller 310614316 840D	441	\N	t	2026-10-15 14:47:13.107574+05:30	2026-10-15 14:47:13.106309	2026-10-23 13:10:03.590366	\N
438	Other controller 3108998179	445	\N	t	2026-10-15 14:47:13.214567+05:30	2026-10-15 14:47:13.148579	2026-10-23 13:10:03.590366	\N
437	Controller 3108998179	444	\N	t	2026-10-15 14:47:13.214974+05:30	2026-10-15 14:47:13.148192	2026-10-23 13:10:03.590366	\N
436	Other controller 310899817	443	\N	t	2026-10-15 14:47:13.219017+05:30	2026-10-15 14:47:13.112429	2026-10-23 13:10:03.590366	\N
435	Controller 310899817	442	\N	t	2026-10-15 14:47:13.219311+05:30	2026-10-15 14:47:13.111971	2026-10-23 13:10:03.590366	\N
440	Other Model Controller 323976619	446	\N	t	2026-10-15 14:47:13.254013+05:30	2026-10-15 14:47:13.241142	2026-10-23 13:10:03.590366	\N
439	Model Controller 323976619	446	\N	t	2026-10-15 14:47:13.254472+05:30	2026-10-15 14:47:13.240503	2026-10-23 13:10:03.590366	\N
442	Spare Controller 325490921	447	\N	t	2026-10-15 14:47:13.262378+05:30	2026-10-15 14:47:13.256637	2026-10-23 13:10:03.590366	\N
441	Renamed Controller 325490921	447	\N	t	2026-10-15 14:47:13.26277+05:30	2026-10-15 14:47:13.256197	2026-10-23 13:10:03.590366	\N
444	Other controller 326315824	450	\N	t	2026-10-15 14:47:13.307916+05:30	2026-10-15 14:47:13.265455	2026-10-23 13:10:03.590366	\N
443	Controller 326315824	449	\N	t	2026-10-15 14:47:13.30824+05:30	2026-10-15 14:47:13.26522	2026-10-23 13:10:03.590366	\N
448	Other controller 3317444279	454	\N	t	2026-10-15 14:47:13.359016+05:30	2026-10-15 14:47:13.330285	2026-10-23 13:10:03.590366	\N
447	Controller 3317444279	453	\N	t	2026-10-15 14:47:13.359244+05:30	2026-10-15 14:47:13.330065	2026-10-23 13:10:03.590366	\N
446	Other controller 331744427	452	\N	t	2026-10-15 14:47:13.362323+05:30	2026-10-15 14:47:13.320093	2026-10-23 13:10:03.590366	\N
445	Controller 331744427	451	\N	t	2026-10-15 14:47:13.362515+05:30	2026-10-15 14:47:13.319864	2026-10-23 13:10:03.590366	\N
452	Other controller 3364423287	458	\N	t	2026-10-15 14:47:13.429815+05:30	2026-10-15 14:47:13.422675	2026-10-23 13:10:03.590366	\N
\.


--
-- Data for Name: countries; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.countries (id, name, code, phone_code, created_at) FROM stdin;
1	India	IND	+91	2026-10-12 10:38:40.418244
2	United States	USA	+1	2026-10-12 10:38:40.418244
\.


--
-- Data for Name: downtime_reasons; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.downtime_reasons (id, user_id, reason_code, reason, status, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: holidays; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.holidays (id, user_id, holiday_type, name, start_date, end_date, week_day, status, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: idle_reasons; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.idle_reasons (id, user_id, reason_code, reason, status, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: licence_keys; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.licence_keys (id, user_id, licence_key, status, is_deleted, deleted_at, created_at, updated_at, duration, expires_on) FROM stdin;
\.


--
-- Data for Name: machine_accuracies; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.machine_accuracies (id, name, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
1	Good	f	\N	2026-12-01 15:39:40.924665+05:30	2026-12-01 15:39:40.924665+05:30
2	Average	f	\N	2026-12-01 15:39:40.924665+05:30	2026-12-01 15:39:40.924665+05:30
3	Poor	f	\N	2026-12-01 15:39:40.924665+05:30	2026-12-01 15:39:40.924665+05:30
\.


--
-- Data for Name: machine_cycles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.machine_cycles (id, machine_id, program_name, schedule_item_id, part_id, process_id, shift_id, shift_date, standard_cycle_sec, status, end_reason, started_at, ended_at, production_sec, hold_sec, downtime_sec, offline_sec, loading_sec, part_count_start, part_count_end, parts_made, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: machine_events; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.machine_events (id, machine_id, collector_shard, event_type, code, message, created_at) FROM stdin;
\.


--
-- Data for Name: machine_live_status; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.machine_live_status (machine_id, collector_shard, is_connected, mode_id, connected_since, last_seen_at, last_change_at, sample_ts, missing_nodes, callback_count, stored_count, dropped_count, error_count, last_error, updated_at) FROM stdin;
\.


--
-- Data for Name: machine_mode_log; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.machine_mode_log (id, machine_id, mode_id, program_name, started_at, ended_at, duration_sec) FROM stdin;
\.


--
-- Data for Name: machine_mode_reasons; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.machine_mode_reasons (id, mode_log_id, downtime_reason_id, idle_reason_id, started_at, ended_at, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: machine_modes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.machine_modes (id, name, mode_for, created_at) FROM stdin;
1	Setup	machine	2026-10-23 13:10:03.590366
2	Loading / Unloading Time	user	2026-10-23 13:10:03.590366
3	In Production	machine	2026-10-23 13:10:03.590366
4	Hold	machine	2026-10-23 13:10:03.590366
5	Idle	machine	2026-10-23 13:10:03.590366
6	Downtime	machine	2026-10-23 13:10:03.590366
7	Planned Downtime	user	2026-10-23 13:10:03.590366
8	Unfinished Cycle	machine	2026-10-23 13:10:03.590366
9	Offline	machine	2026-10-23 13:10:03.590366
10	Resume Cycle	machine	2026-10-23 13:10:03.590366
11	End Cycle	machine	2026-10-23 13:10:03.590366
12	Rapid Mode	machine	2026-10-23 13:10:03.590366
13	Leave Planned Downtime	user	2026-10-23 13:10:03.590366
\.


--
-- Data for Name: machine_telementry; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.machine_telementry (machine_id, variable_id, value, recorded_at) FROM stdin;
\.


--
-- Data for Name: machine_variable_values; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.machine_variable_values (machine_id, variable_id, value, updated_at) FROM stdin;
\.


--
-- Data for Name: machine_variables; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.machine_variables (id, machine_id, is_enabled, source, address, deadband, min_interval_ms, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: machines; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.machines (id, user_id, machine_type_id, product_id, name, serial_number, live_ip, port, username, password, local_ip, brand_id, controller_id, controller_version, accuracy_id, line_id, installation_date, bill_date, warranty_date, amc, is_insured, online_status, maintenance_required, hourly_cost, status, is_monitor, online_date, offline_date, mode_id, controller_version_type, health_ids, longitude, latitude, cycle_analysis, machine_system_type, security_mode, is_deleted, deleted_at, created_at, updated_at, model_id, user_country_id, user_state_id, user_city_id, branch_id, user_location_id, user_shop_id, user_cell_id, user_supervisor_id) FROM stdin;
\.


--
-- Data for Name: maintenance_tasks; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.maintenance_tasks (id, description, status, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
1	Check Axis and Spindle lubrication tank level	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
2	Check for any kind of warning message	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
3	Check for any Oil leakage	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
4	Check for any leakage in chiller lines	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
5	Check no interlock by passed	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
6	Clean Panel AC Filter	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
7	Maintain Chilling medium tank levelon chiller	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
8	Clean OP, KB and MCP	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
9	Check spindle and axes noise in moving/running condition	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
10	Check input air pressure	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
11	Check movement and noise in chip conveyor chain and gear box	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
12	Check all external covers, doors, windows are properly closed	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
13	Check for any Hyd. Oil leakage	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
14	Clean machine main table and internal covers	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
15	Check CTS filter pressure gauge	active	f	\N	2026-12-01 15:39:40.873537+05:30	2026-12-01 15:39:40.873537+05:30
\.


--
-- Data for Name: models; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.models (id, controller_id, name, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
40	152	09809	f	\N	2026-10-14 10:37:01.390476+05:30	2026-10-14 10:37:01.390476+05:30
41	151	09789897	f	\N	2026-10-14 10:37:06.427052+05:30	2026-10-14 10:37:06.427052+05:30
42	151	Medhurst	f	\N	2026-10-14 10:37:12.794114+05:30	2026-10-14 10:37:19.440001+05:30
39	151	hello	t	2026-10-14 10:37:22.813812+05:30	2026-10-14 10:36:56.0576+05:30	2026-10-14 10:37:22.813812+05:30
104	230	Other model 1932926019	t	2026-10-14 15:28:02.064408+05:30	2026-10-14 15:28:01.995543+05:30	2026-10-14 15:28:02.064408+05:30
45	160	Model 9539817	t	2026-10-14 11:57:30.111515+05:30	2026-10-14 11:57:30.110378+05:30	2026-10-14 11:57:30.111515+05:30
103	229	Model 1932926019	t	2026-10-14 15:28:02.064735+05:30	2026-10-14 15:28:01.995246+05:30	2026-10-14 15:28:02.064735+05:30
43	159	Model 9539817 Updated	t	2026-10-14 11:57:30.118525+05:30	2026-10-14 11:57:30.098086+05:30	2026-10-14 11:57:30.118525+05:30
102	228	Other model 193292601	t	2026-10-14 15:28:02.069324+05:30	2026-10-14 15:28:01.960392+05:30	2026-10-14 15:28:02.069324+05:30
101	227	Model 193292601	t	2026-10-14 15:28:02.069593+05:30	2026-10-14 15:28:01.948883+05:30	2026-10-14 15:28:02.069593+05:30
46	161	Renamed Model 12098819	t	2026-10-14 11:57:30.131468+05:30	2026-10-14 11:57:30.12288+05:30	2026-10-14 11:57:30.131468+05:30
48	164	Other model 13336822	t	2026-10-14 11:57:30.216694+05:30	2026-10-14 11:57:30.136822+05:30	2026-10-14 11:57:30.216694+05:30
47	163	Model 13336822	t	2026-10-14 11:57:30.216941+05:30	2026-10-14 11:57:30.136482+05:30	2026-10-14 11:57:30.216941+05:30
107	232	Model 207266002	t	2026-10-14 15:28:02.080179+05:30	2026-10-14 15:28:02.079144+05:30	2026-10-14 15:28:02.080179+05:30
51	172	Model 68041017	t	2026-10-14 12:07:00.702721+05:30	2026-10-14 12:07:00.700031+05:30	2026-10-14 12:07:00.702721+05:30
105	231	Model 207266002 Updated	t	2026-10-14 15:28:02.087151+05:30	2026-10-14 15:28:02.076406+05:30	2026-10-14 15:28:02.087151+05:30
49	171	Model 68041017 Updated	t	2026-10-14 12:07:00.713486+05:30	2026-10-14 12:07:00.688861+05:30	2026-10-14 12:07:00.713486+05:30
52	173	Renamed Model 71813419	t	2026-10-14 12:07:00.729059+05:30	2026-10-14 12:07:00.721002+05:30	2026-10-14 12:07:00.729059+05:30
109	234	Other model 209017604	t	2026-10-14 15:28:02.138375+05:30	2026-10-14 15:28:02.094325+05:30	2026-10-14 15:28:02.138375+05:30
108	233	Model 209017604	t	2026-10-14 15:28:02.138657+05:30	2026-10-14 15:28:02.093975+05:30	2026-10-14 15:28:02.138657+05:30
54	176	Other model 73394922	t	2026-10-14 12:07:00.817415+05:30	2026-10-14 12:07:00.740237+05:30	2026-10-14 12:07:00.817415+05:30
53	175	Model 73394922	t	2026-10-14 12:07:00.817711+05:30	2026-10-14 12:07:00.739858+05:30	2026-10-14 12:07:00.817711+05:30
58	180	Other model B83246528	t	2026-10-14 12:07:01.144777+05:30	2026-10-14 12:07:00.852724+05:30	2026-10-14 12:07:01.144777+05:30
57	179	Model B83246528	t	2026-10-14 12:07:01.145056+05:30	2026-10-14 12:07:00.852456+05:30	2026-10-14 12:07:01.145056+05:30
56	178	Other model A83246528	t	2026-10-14 12:07:01.15011+05:30	2026-10-14 12:07:00.835177+05:30	2026-10-14 12:07:01.15011+05:30
55	177	Model A83246528	t	2026-10-14 12:07:01.150557+05:30	2026-10-14 12:07:00.834863+05:30	2026-10-14 12:07:01.150557+05:30
113	238	Other model 2140857059	t	2026-10-14 15:28:02.187309+05:30	2026-10-14 15:28:02.155513+05:30	2026-10-14 15:28:02.187309+05:30
112	237	Model 2140857059	t	2026-10-14 15:28:02.187589+05:30	2026-10-14 15:28:02.155261+05:30	2026-10-14 15:28:02.187589+05:30
60	182	Other model 847312702	t	2026-10-14 12:07:08.56133+05:30	2026-10-14 12:07:08.483073+05:30	2026-10-14 12:07:08.56133+05:30
59	181	Model 847312702	t	2026-10-14 12:07:08.561756+05:30	2026-10-14 12:07:08.480122+05:30	2026-10-14 12:07:08.561756+05:30
111	236	Other model 214085705	t	2026-10-14 15:28:02.191075+05:30	2026-10-14 15:28:02.144238+05:30	2026-10-14 15:28:02.191075+05:30
110	235	Model 214085705	t	2026-10-14 15:28:02.191315+05:30	2026-10-14 15:28:02.143961+05:30	2026-10-14 15:28:02.191315+05:30
64	186	Other model B857087506	t	2026-10-14 12:07:08.862301+05:30	2026-10-14 12:07:08.587016+05:30	2026-10-14 12:07:08.862301+05:30
63	185	Model B857087506	t	2026-10-14 12:07:08.862541+05:30	2026-10-14 12:07:08.586737+05:30	2026-10-14 12:07:08.862541+05:30
62	184	Other model A857087506	t	2026-10-14 12:07:08.866875+05:30	2026-10-14 12:07:08.574051+05:30	2026-10-14 12:07:08.866875+05:30
61	183	Model A857087506	t	2026-10-14 12:07:08.867194+05:30	2026-10-14 12:07:08.57375+05:30	2026-10-14 12:07:08.867194+05:30
117	242	Other model 1589422019	t	2026-10-14 15:41:11.777159+05:30	2026-10-14 15:41:11.688513+05:30	2026-10-14 15:41:11.777159+05:30
67	194	Model 894911517	t	2026-10-14 12:41:48.965426+05:30	2026-10-14 12:41:48.964167+05:30	2026-10-14 12:41:48.965426+05:30
116	241	Model 1589422019	t	2026-10-14 15:41:11.777555+05:30	2026-10-14 15:41:11.688136+05:30	2026-10-14 15:41:11.777555+05:30
65	193	Model 894911517 Updated	t	2026-10-14 12:41:48.976546+05:30	2026-10-14 12:41:48.952682+05:30	2026-10-14 12:41:48.976546+05:30
115	240	Other model 158942201	t	2026-10-14 15:41:11.78265+05:30	2026-10-14 15:41:11.646741+05:30	2026-10-14 15:41:11.78265+05:30
114	239	Model 158942201	t	2026-10-14 15:41:11.782895+05:30	2026-10-14 15:41:11.634811+05:30	2026-10-14 15:41:11.782895+05:30
68	195	Renamed Model 897943019	t	2026-10-14 12:41:48.991389+05:30	2026-10-14 12:41:48.981337+05:30	2026-10-14 12:41:48.991389+05:30
70	198	Other model 899315822	t	2026-10-14 12:41:49.094284+05:30	2026-10-14 12:41:48.996622+05:30	2026-10-14 12:41:49.094284+05:30
69	197	Model 899315822	t	2026-10-14 12:41:49.094547+05:30	2026-10-14 12:41:48.996295+05:30	2026-10-14 12:41:49.094547+05:30
121	246	Other model 1785631029	t	2026-10-14 15:41:11.837271+05:30	2026-10-14 15:41:11.80619+05:30	2026-10-14 15:41:11.837271+05:30
120	245	Model 1785631029	t	2026-10-14 15:41:11.837534+05:30	2026-10-14 15:41:11.805887+05:30	2026-10-14 15:41:11.837534+05:30
74	202	Other model B911479328	t	2026-10-14 12:41:49.446454+05:30	2026-10-14 12:41:49.139788+05:30	2026-10-14 12:41:49.446454+05:30
73	201	Model B911479328	t	2026-10-14 12:41:49.446785+05:30	2026-10-14 12:41:49.13928+05:30	2026-10-14 12:41:49.446785+05:30
72	200	Other model A911479328	t	2026-10-14 12:41:49.452541+05:30	2026-10-14 12:41:49.118158+05:30	2026-10-14 12:41:49.452541+05:30
71	199	Model A911479328	t	2026-10-14 12:41:49.452875+05:30	2026-10-14 12:41:49.117794+05:30	2026-10-14 12:41:49.452875+05:30
119	244	Other model 178563102	t	2026-10-14 15:41:11.841847+05:30	2026-10-14 15:41:11.789535+05:30	2026-10-14 15:41:11.841847+05:30
118	243	Model 178563102	t	2026-10-14 15:41:11.842116+05:30	2026-10-14 15:41:11.789147+05:30	2026-10-14 15:41:11.842116+05:30
78	206	Other model 3279490019	t	2026-10-14 12:55:13.595148+05:30	2026-10-14 12:55:13.492171+05:30	2026-10-14 12:55:13.595148+05:30
77	205	Model 3279490019	t	2026-10-14 12:55:13.595546+05:30	2026-10-14 12:55:13.491836+05:30	2026-10-14 12:55:13.595546+05:30
76	204	Other model 327949001	t	2026-10-14 12:55:13.601735+05:30	2026-10-14 12:55:13.359355+05:30	2026-10-14 12:55:13.601735+05:30
75	203	Model 327949001	t	2026-10-14 12:55:13.602029+05:30	2026-10-14 12:55:13.340528+05:30	2026-10-14 12:55:13.602029+05:30
125	250	Other model 5730982019	t	2026-10-14 15:51:05.96898+05:30	2026-10-14 15:51:05.836407+05:30	2026-10-14 15:51:05.96898+05:30
81	208	Model 765262501	t	2026-10-14 12:55:27.680659+05:30	2026-10-14 12:55:27.673401+05:30	2026-10-14 12:55:27.680659+05:30
124	249	Model 5730982019	t	2026-10-14 15:51:05.970369+05:30	2026-10-14 15:51:05.836018+05:30	2026-10-14 15:51:05.970369+05:30
79	207	Model 765262501 Updated	t	2026-10-14 12:55:27.693322+05:30	2026-10-14 12:55:27.6672+05:30	2026-10-14 12:55:27.693322+05:30
123	248	Other model 573098201	t	2026-10-14 15:51:05.995111+05:30	2026-10-14 15:51:05.79656+05:30	2026-10-14 15:51:05.995111+05:30
122	247	Model 573098201	t	2026-10-14 15:51:05.995485+05:30	2026-10-14 15:51:05.789946+05:30	2026-10-14 15:51:05.995485+05:30
83	210	Other model 769633603	t	2026-10-14 12:55:27.776774+05:30	2026-10-14 12:55:27.704896+05:30	2026-10-14 12:55:27.776774+05:30
82	209	Model 769633603	t	2026-10-14 12:55:27.777049+05:30	2026-10-14 12:55:27.704476+05:30	2026-10-14 12:55:27.777049+05:30
87	214	Other model 7779789049	t	2026-10-14 12:55:27.834516+05:30	2026-10-14 12:55:27.797291+05:30	2026-10-14 12:55:27.834516+05:30
86	213	Model 7779789049	t	2026-10-14 12:55:27.834762+05:30	2026-10-14 12:55:27.797026+05:30	2026-10-14 12:55:27.834762+05:30
85	212	Other model 777978904	t	2026-10-14 12:55:27.838445+05:30	2026-10-14 12:55:27.782578+05:30	2026-10-14 12:55:27.838445+05:30
84	211	Model 777978904	t	2026-10-14 12:55:27.838706+05:30	2026-10-14 12:55:27.782259+05:30	2026-10-14 12:55:27.838706+05:30
129	254	Other model 6003831029	t	2026-10-14 15:51:06.110286+05:30	2026-10-14 15:51:06.035925+05:30	2026-10-14 15:51:06.110286+05:30
128	253	Model 6003831029	t	2026-10-14 15:51:06.11107+05:30	2026-10-14 15:51:06.035398+05:30	2026-10-14 15:51:06.11107+05:30
127	252	Other model 600383102	t	2026-10-14 15:51:06.119375+05:30	2026-10-14 15:51:06.010009+05:30	2026-10-14 15:51:06.119375+05:30
126	251	Model 600383102	t	2026-10-14 15:51:06.120908+05:30	2026-10-14 15:51:06.009507+05:30	2026-10-14 15:51:06.120908+05:30
91	218	Other model 161897019	t	2026-10-14 15:27:40.359322+05:30	2026-10-14 15:27:40.27347+05:30	2026-10-14 15:27:40.359322+05:30
90	217	Model 161897019	t	2026-10-14 15:27:40.359715+05:30	2026-10-14 15:27:40.273105+05:30	2026-10-14 15:27:40.359715+05:30
89	216	Other model 16189701	t	2026-10-14 15:27:40.364995+05:30	2026-10-14 15:27:40.226618+05:30	2026-10-14 15:27:40.364995+05:30
88	215	Model 16189701	t	2026-10-14 15:27:40.365464+05:30	2026-10-14 15:27:40.213755+05:30	2026-10-14 15:27:40.365464+05:30
94	220	Model 36865502	t	2026-10-14 15:27:40.382461+05:30	2026-10-14 15:27:40.379664+05:30	2026-10-14 15:27:40.382461+05:30
92	219	Model 36865502 Updated	t	2026-10-14 15:27:40.395781+05:30	2026-10-14 15:27:40.374865+05:30	2026-10-14 15:27:40.395781+05:30
133	264	Other model 8387817179	t	2026-10-14 16:09:28.481206+05:30	2026-10-14 16:09:28.425389+05:30	2026-10-14 16:09:28.481206+05:30
132	263	Model 8387817179	t	2026-10-14 16:09:28.481559+05:30	2026-10-14 16:09:28.424972+05:30	2026-10-14 16:09:28.481559+05:30
96	222	Other model 40066304	t	2026-10-14 15:27:40.468521+05:30	2026-10-14 15:27:40.411913+05:30	2026-10-14 15:27:40.468521+05:30
95	221	Model 40066304	t	2026-10-14 15:27:40.46891+05:30	2026-10-14 15:27:40.411596+05:30	2026-10-14 15:27:40.46891+05:30
131	262	Other model 838781717	t	2026-10-14 16:09:28.487267+05:30	2026-10-14 16:09:28.392752+05:30	2026-10-14 16:09:28.487267+05:30
130	261	Model 838781717	t	2026-10-14 16:09:28.487575+05:30	2026-10-14 16:09:28.390772+05:30	2026-10-14 16:09:28.487575+05:30
100	226	Other model 471232059	t	2026-10-14 15:27:40.542144+05:30	2026-10-14 15:27:40.48625+05:30	2026-10-14 15:27:40.542144+05:30
99	225	Model 471232059	t	2026-10-14 15:27:40.542469+05:30	2026-10-14 15:27:40.486012+05:30	2026-10-14 15:27:40.542469+05:30
98	224	Other model 47123205	t	2026-10-14 15:27:40.546596+05:30	2026-10-14 15:27:40.4749+05:30	2026-10-14 15:27:40.546596+05:30
97	223	Model 47123205	t	2026-10-14 15:27:40.546946+05:30	2026-10-14 15:27:40.474614+05:30	2026-10-14 15:27:40.546946+05:30
136	266	Model 849088318	t	2026-10-14 16:09:28.496211+05:30	2026-10-14 16:09:28.495266+05:30	2026-10-14 16:09:28.496211+05:30
134	265	Model 849088318 Updated	t	2026-10-14 16:09:28.501521+05:30	2026-10-14 16:09:28.493286+05:30	2026-10-14 16:09:28.501521+05:30
137	267	Renamed Model 850316820	t	2026-10-14 16:09:28.512498+05:30	2026-10-14 16:09:28.505121+05:30	2026-10-14 16:09:28.512498+05:30
139	270	Other model 851444423	t	2026-10-14 16:09:28.559499+05:30	2026-10-14 16:09:28.519333+05:30	2026-10-14 16:09:28.559499+05:30
138	269	Model 851444423	t	2026-10-14 16:09:28.559849+05:30	2026-10-14 16:09:28.519056+05:30	2026-10-14 16:09:28.559849+05:30
140	271	Model 856771526	t	2026-10-14 16:09:28.62154+05:30	2026-10-14 16:09:28.571611+05:30	2026-10-14 16:09:28.62154+05:30
143	274	Other model 8567715269	t	2026-10-14 16:09:28.617656+05:30	2026-10-14 16:09:28.586117+05:30	2026-10-14 16:09:28.617656+05:30
142	273	Model 8567715269	t	2026-10-14 16:09:28.617935+05:30	2026-10-14 16:09:28.585777+05:30	2026-10-14 16:09:28.617935+05:30
141	272	Other model 856771526	t	2026-10-14 16:09:28.621325+05:30	2026-10-14 16:09:28.571891+05:30	2026-10-14 16:09:28.621325+05:30
215	364	Other model 9339817019	t	2026-10-15 12:45:29.515907+05:30	2026-10-15 12:45:29.427908+05:30	2026-10-15 12:45:29.515907+05:30
214	363	Model 9339817019	t	2026-10-15 12:45:29.516294+05:30	2026-10-15 12:45:29.427477+05:30	2026-10-15 12:45:29.516294+05:30
213	362	Other model 933981701	t	2026-10-15 12:45:29.520605+05:30	2026-10-15 12:45:29.381195+05:30	2026-10-15 12:45:29.520605+05:30
212	361	Model 933981701	t	2026-10-15 12:45:29.520843+05:30	2026-10-15 12:45:29.366475+05:30	2026-10-15 12:45:29.520843+05:30
147	278	Other model B868524232	t	2026-10-14 16:09:29.164548+05:30	2026-10-14 16:09:28.698231+05:30	2026-10-14 16:09:29.164548+05:30
146	277	Model B868524232	t	2026-10-14 16:09:29.164891+05:30	2026-10-14 16:09:28.69796+05:30	2026-10-14 16:09:29.164891+05:30
145	276	Other model A868524232	t	2026-10-14 16:09:29.169762+05:30	2026-10-14 16:09:28.688002+05:30	2026-10-14 16:09:29.169762+05:30
144	275	Model A868524232	t	2026-10-14 16:09:29.170084+05:30	2026-10-14 16:09:28.68773+05:30	2026-10-14 16:09:29.170084+05:30
218	366	Model 953600103	t	2026-10-15 12:45:29.543273+05:30	2026-10-15 12:45:29.54212+05:30	2026-10-15 12:45:29.543273+05:30
151	282	Other model 5216632019	t	2026-10-14 16:26:15.710994+05:30	2026-10-14 16:26:15.583415+05:30	2026-10-14 16:26:15.710994+05:30
150	281	Model 5216632019	t	2026-10-14 16:26:15.711513+05:30	2026-10-14 16:26:15.582698+05:30	2026-10-14 16:26:15.711513+05:30
149	280	Other model 521663201	t	2026-10-14 16:26:15.718647+05:30	2026-10-14 16:26:15.328923+05:30	2026-10-14 16:26:15.718647+05:30
148	279	Model 521663201	t	2026-10-14 16:26:15.719067+05:30	2026-10-14 16:26:15.316215+05:30	2026-10-14 16:26:15.719067+05:30
216	365	Model 953600103 Updated	t	2026-10-15 12:45:29.551031+05:30	2026-10-15 12:45:29.539481+05:30	2026-10-15 12:45:29.551031+05:30
153	284	Other model 572189502	t	2026-10-14 16:26:15.772704+05:30	2026-10-14 16:26:15.725389+05:30	2026-10-14 16:26:15.772704+05:30
152	283	Model 572189502	t	2026-10-14 16:26:15.772969+05:30	2026-10-14 16:26:15.725051+05:30	2026-10-14 16:26:15.772969+05:30
219	367	Renamed Model 955381305	t	2026-10-15 12:45:29.562051+05:30	2026-10-15 12:45:29.55628+05:30	2026-10-15 12:45:29.562051+05:30
157	288	Other model 5775058039	t	2026-10-14 16:26:15.816664+05:30	2026-10-14 16:26:15.789395+05:30	2026-10-14 16:26:15.816664+05:30
156	287	Model 5775058039	t	2026-10-14 16:26:15.816857+05:30	2026-10-14 16:26:15.789053+05:30	2026-10-14 16:26:15.816857+05:30
155	286	Other model 577505803	t	2026-10-14 16:26:15.81994+05:30	2026-10-14 16:26:15.778785+05:30	2026-10-14 16:26:15.81994+05:30
154	285	Model 577505803	t	2026-10-14 16:26:15.820131+05:30	2026-10-14 16:26:15.778472+05:30	2026-10-14 16:26:15.820131+05:30
221	370	Other model 956490108	t	2026-10-15 12:45:29.611692+05:30	2026-10-15 12:45:29.568006+05:30	2026-10-15 12:45:29.611692+05:30
220	369	Model 956490108	t	2026-10-15 12:45:29.611983+05:30	2026-10-15 12:45:29.567779+05:30	2026-10-15 12:45:29.611983+05:30
161	298	Other model 7640435179	t	2026-10-15 10:20:47.78322+05:30	2026-10-15 10:20:47.688061+05:30	2026-10-15 10:20:47.78322+05:30
160	297	Model 7640435179	t	2026-10-15 10:20:47.784318+05:30	2026-10-15 10:20:47.687721+05:30	2026-10-15 10:20:47.784318+05:30
159	296	Other model 764043517	t	2026-10-15 10:20:47.789199+05:30	2026-10-15 10:20:47.653705+05:30	2026-10-15 10:20:47.789199+05:30
158	295	Model 764043517	t	2026-10-15 10:20:47.789534+05:30	2026-10-15 10:20:47.643678+05:30	2026-10-15 10:20:47.789534+05:30
164	300	Model 779250818	t	2026-10-15 10:20:47.798295+05:30	2026-10-15 10:20:47.797233+05:30	2026-10-15 10:20:47.798295+05:30
225	374	Other model 9615119099	t	2026-10-15 12:45:29.655795+05:30	2026-10-15 12:45:29.627202+05:30	2026-10-15 12:45:29.655795+05:30
162	299	Model 779250818 Updated	t	2026-10-15 10:20:47.803783+05:30	2026-10-15 10:20:47.79511+05:30	2026-10-15 10:20:47.803783+05:30
224	373	Model 9615119099	t	2026-10-15 12:45:29.65602+05:30	2026-10-15 12:45:29.626954+05:30	2026-10-15 12:45:29.65602+05:30
223	372	Other model 961511909	t	2026-10-15 12:45:29.659491+05:30	2026-10-15 12:45:29.617966+05:30	2026-10-15 12:45:29.659491+05:30
165	301	Renamed Model 780558820	t	2026-10-15 10:20:47.813558+05:30	2026-10-15 10:20:47.807588+05:30	2026-10-15 10:20:47.813558+05:30
222	371	Model 961511909	t	2026-10-15 12:45:29.659707+05:30	2026-10-15 12:45:29.617748+05:30	2026-10-15 12:45:29.659707+05:30
167	304	Other model 781488023	t	2026-10-15 10:20:47.859594+05:30	2026-10-15 10:20:47.817999+05:30	2026-10-15 10:20:47.859594+05:30
166	303	Model 781488023	t	2026-10-15 10:20:47.859903+05:30	2026-10-15 10:20:47.817715+05:30	2026-10-15 10:20:47.859903+05:30
229	378	Other model 9500979019	t	2026-10-15 12:45:39.633919+05:30	2026-10-15 12:45:39.550784+05:30	2026-10-15 12:45:39.633919+05:30
171	308	Other model 7870395269	t	2026-10-15 10:20:47.925914+05:30	2026-10-15 10:20:47.884351+05:30	2026-10-15 10:20:47.925914+05:30
170	307	Model 7870395269	t	2026-10-15 10:20:47.92621+05:30	2026-10-15 10:20:47.884061+05:30	2026-10-15 10:20:47.92621+05:30
169	306	Other model 787039526	t	2026-10-15 10:20:47.930216+05:30	2026-10-15 10:20:47.873649+05:30	2026-10-15 10:20:47.930216+05:30
168	305	Model 787039526	t	2026-10-15 10:20:47.930449+05:30	2026-10-15 10:20:47.873337+05:30	2026-10-15 10:20:47.930449+05:30
228	377	Model 9500979019	t	2026-10-15 12:45:39.634275+05:30	2026-10-15 12:45:39.550433+05:30	2026-10-15 12:45:39.634275+05:30
227	376	Other model 950097901	t	2026-10-15 12:45:39.639493+05:30	2026-10-15 12:45:39.518548+05:30	2026-10-15 12:45:39.639493+05:30
226	375	Model 950097901	t	2026-10-15 12:45:39.640706+05:30	2026-10-15 12:45:39.515193+05:30	2026-10-15 12:45:39.640706+05:30
175	312	Other model B801317832	t	2026-10-15 10:20:48.484992+05:30	2026-10-15 10:20:48.183487+05:30	2026-10-15 10:20:48.484992+05:30
174	311	Model B801317832	t	2026-10-15 10:20:48.485293+05:30	2026-10-15 10:20:48.1832+05:30	2026-10-15 10:20:48.485293+05:30
173	310	Other model A801317832	t	2026-10-15 10:20:48.489484+05:30	2026-10-15 10:20:48.015474+05:30	2026-10-15 10:20:48.489484+05:30
172	309	Model A801317832	t	2026-10-15 10:20:48.489717+05:30	2026-10-15 10:20:48.01526+05:30	2026-10-15 10:20:48.489717+05:30
232	380	Model 965773003	t	2026-10-15 12:45:39.666438+05:30	2026-10-15 12:45:39.66519+05:30	2026-10-15 12:45:39.666438+05:30
179	322	Other model 5742727179	t	2026-10-15 12:22:15.899923+05:30	2026-10-15 12:22:15.824879+05:30	2026-10-15 12:22:15.899923+05:30
178	321	Model 5742727179	t	2026-10-15 12:22:15.900211+05:30	2026-10-15 12:22:15.824551+05:30	2026-10-15 12:22:15.900211+05:30
177	320	Other model 574272717	t	2026-10-15 12:22:15.904367+05:30	2026-10-15 12:22:15.762542+05:30	2026-10-15 12:22:15.904367+05:30
176	319	Model 574272717	t	2026-10-15 12:22:15.904611+05:30	2026-10-15 12:22:15.748026+05:30	2026-10-15 12:22:15.904611+05:30
230	379	Model 965773003 Updated	t	2026-10-15 12:45:39.673706+05:30	2026-10-15 12:45:39.662247+05:30	2026-10-15 12:45:39.673706+05:30
182	324	Model 592472619	t	2026-10-15 12:22:15.929953+05:30	2026-10-15 12:22:15.928987+05:30	2026-10-15 12:22:15.929953+05:30
233	381	Renamed Model 967780505	t	2026-10-15 12:45:39.690149+05:30	2026-10-15 12:45:39.681488+05:30	2026-10-15 12:45:39.690149+05:30
180	323	Model 592472619 Updated	t	2026-10-15 12:22:15.935483+05:30	2026-10-15 12:22:15.927146+05:30	2026-10-15 12:22:15.935483+05:30
183	325	Renamed Model 593848321	t	2026-10-15 12:22:15.945755+05:30	2026-10-15 12:22:15.94003+05:30	2026-10-15 12:22:15.945755+05:30
235	384	Other model 969307208	t	2026-10-15 12:45:39.748844+05:30	2026-10-15 12:45:39.696705+05:30	2026-10-15 12:45:39.748844+05:30
234	383	Model 969307208	t	2026-10-15 12:45:39.749093+05:30	2026-10-15 12:45:39.6964+05:30	2026-10-15 12:45:39.749093+05:30
185	328	Other model 594722624	t	2026-10-15 12:22:15.994433+05:30	2026-10-15 12:22:15.950536+05:30	2026-10-15 12:22:15.994433+05:30
184	327	Model 594722624	t	2026-10-15 12:22:15.994835+05:30	2026-10-15 12:22:15.950311+05:30	2026-10-15 12:22:15.994835+05:30
189	332	Other model 6005302279	t	2026-10-15 12:22:16.064099+05:30	2026-10-15 12:22:16.019017+05:30	2026-10-15 12:22:16.064099+05:30
188	331	Model 6005302279	t	2026-10-15 12:22:16.064425+05:30	2026-10-15 12:22:16.018649+05:30	2026-10-15 12:22:16.064425+05:30
187	330	Other model 600530227	t	2026-10-15 12:22:16.069251+05:30	2026-10-15 12:22:16.008698+05:30	2026-10-15 12:22:16.069251+05:30
186	329	Model 600530227	t	2026-10-15 12:22:16.069653+05:30	2026-10-15 12:22:16.008441+05:30	2026-10-15 12:22:16.069653+05:30
238	387	Model 9751276099	t	2026-10-15 12:45:39.803377+05:30	2026-10-15 12:45:39.764368+05:30	2026-10-15 12:45:39.803377+05:30
237	386	Other model 975127609	t	2026-10-15 12:45:39.806328+05:30	2026-10-15 12:45:39.754043+05:30	2026-10-15 12:45:39.806328+05:30
193	336	Other model B613948633	t	2026-10-15 12:22:16.455577+05:30	2026-10-15 12:22:16.150913+05:30	2026-10-15 12:22:16.455577+05:30
192	335	Model B613948633	t	2026-10-15 12:22:16.455929+05:30	2026-10-15 12:22:16.15064+05:30	2026-10-15 12:22:16.455929+05:30
191	334	Other model A613948633	t	2026-10-15 12:22:16.460089+05:30	2026-10-15 12:22:16.142466+05:30	2026-10-15 12:22:16.460089+05:30
190	333	Model A613948633	t	2026-10-15 12:22:16.460277+05:30	2026-10-15 12:22:16.142241+05:30	2026-10-15 12:22:16.460277+05:30
197	346	Other model 6850317179	t	2026-10-15 12:22:26.942597+05:30	2026-10-15 12:22:26.879803+05:30	2026-10-15 12:22:26.942597+05:30
196	345	Model 6850317179	t	2026-10-15 12:22:26.94302+05:30	2026-10-15 12:22:26.879432+05:30	2026-10-15 12:22:26.94302+05:30
195	344	Other model 685031717	t	2026-10-15 12:22:26.95735+05:30	2026-10-15 12:22:26.85532+05:30	2026-10-15 12:22:26.95735+05:30
194	343	Model 685031717	t	2026-10-15 12:22:26.957707+05:30	2026-10-15 12:22:26.854618+05:30	2026-10-15 12:22:26.957707+05:30
200	348	Model 700032119	t	2026-10-15 12:22:27.007543+05:30	2026-10-15 12:22:27.006368+05:30	2026-10-15 12:22:27.007543+05:30
198	347	Model 700032119 Updated	t	2026-10-15 12:22:27.014364+05:30	2026-10-15 12:22:27.003549+05:30	2026-10-15 12:22:27.014364+05:30
201	349	Renamed Model 701650721	t	2026-10-15 12:22:27.023858+05:30	2026-10-15 12:22:27.018731+05:30	2026-10-15 12:22:27.023858+05:30
203	352	Other model 702718024	t	2026-10-15 12:22:27.081498+05:30	2026-10-15 12:22:27.031271+05:30	2026-10-15 12:22:27.081498+05:30
202	351	Model 702718024	t	2026-10-15 12:22:27.081854+05:30	2026-10-15 12:22:27.030926+05:30	2026-10-15 12:22:27.081854+05:30
207	356	Other model 7093317279	t	2026-10-15 12:22:27.175051+05:30	2026-10-15 12:22:27.121864+05:30	2026-10-15 12:22:27.175051+05:30
206	355	Model 7093317279	t	2026-10-15 12:22:27.175296+05:30	2026-10-15 12:22:27.121525+05:30	2026-10-15 12:22:27.175296+05:30
205	354	Other model 709331727	t	2026-10-15 12:22:27.180703+05:30	2026-10-15 12:22:27.096429+05:30	2026-10-15 12:22:27.180703+05:30
204	353	Model 709331727	t	2026-10-15 12:22:27.187356+05:30	2026-10-15 12:22:27.096178+05:30	2026-10-15 12:22:27.187356+05:30
211	360	Other model B725678733	t	2026-10-15 12:22:27.591528+05:30	2026-10-15 12:22:27.271842+05:30	2026-10-15 12:22:27.591528+05:30
210	359	Model B725678733	t	2026-10-15 12:22:27.591828+05:30	2026-10-15 12:22:27.271531+05:30	2026-10-15 12:22:27.591828+05:30
209	358	Other model A725678733	t	2026-10-15 12:22:27.611855+05:30	2026-10-15 12:22:27.259816+05:30	2026-10-15 12:22:27.611855+05:30
208	357	Model A725678733	t	2026-10-15 12:22:27.612179+05:30	2026-10-15 12:22:27.259567+05:30	2026-10-15 12:22:27.612179+05:30
239	388	Other model 9751276099	t	2026-10-15 12:45:39.802128+05:30	2026-10-15 12:45:39.764732+05:30	2026-10-15 12:45:39.802128+05:30
236	385	Model 975127609	t	2026-10-15 12:45:39.80652+05:30	2026-10-15 12:45:39.753814+05:30	2026-10-15 12:45:39.80652+05:30
299	460	Other model 4136728017	t	2026-10-15 14:47:24.299881+05:30	2026-10-15 14:47:24.290639+05:30	2026-10-15 14:47:24.299881+05:30
298	459	Model 4136728017	t	2026-10-15 14:47:24.300304+05:30	2026-10-15 14:47:24.290345+05:30	2026-10-15 14:47:24.300304+05:30
297	458	Other model 413672801	t	2026-10-15 14:47:24.309497+05:30	2026-10-15 14:47:24.154537+05:30	2026-10-15 14:47:24.309497+05:30
243	398	Other model 5312311179	t	2026-10-15 12:46:25.436866+05:30	2026-10-15 12:46:25.364761+05:30	2026-10-15 12:46:25.436866+05:30
242	397	Model 5312311179	t	2026-10-15 12:46:25.437334+05:30	2026-10-15 12:46:25.364303+05:30	2026-10-15 12:46:25.437334+05:30
241	396	Other model 531231117	t	2026-10-15 12:46:25.442884+05:30	2026-10-15 12:46:25.317068+05:30	2026-10-15 12:46:25.442884+05:30
240	395	Model 531231117	t	2026-10-15 12:46:25.443265+05:30	2026-10-15 12:46:25.31621+05:30	2026-10-15 12:46:25.443265+05:30
296	457	Model 413672801	t	2026-10-15 14:47:24.309763+05:30	2026-10-15 14:47:24.151882+05:30	2026-10-15 14:47:24.309763+05:30
246	400	Model 546648519	t	2026-10-15 12:46:25.475797+05:30	2026-10-15 12:46:25.473382+05:30	2026-10-15 12:46:25.475797+05:30
244	399	Model 546648519 Updated	t	2026-10-15 12:46:25.482659+05:30	2026-10-15 12:46:25.469546+05:30	2026-10-15 12:46:25.482659+05:30
303	470	Other model 9357578179	t	2026-10-26 11:18:53.049925+05:30	2026-10-26 11:18:51.541727+05:30	2026-10-26 11:18:53.049925+05:30
247	401	Renamed Model 548655221	t	2026-10-15 12:46:25.498367+05:30	2026-10-15 12:46:25.491944+05:30	2026-10-15 12:46:25.498367+05:30
302	469	Model 9357578179	t	2026-10-26 11:18:53.050389+05:30	2026-10-26 11:18:51.540728+05:30	2026-10-26 11:18:53.050389+05:30
301	468	Other model 935757817	t	2026-10-26 11:18:53.064665+05:30	2026-10-26 11:18:49.491647+05:30	2026-10-26 11:18:53.064665+05:30
249	404	Other model 550013024	t	2026-10-15 12:46:25.546416+05:30	2026-10-15 12:46:25.503127+05:30	2026-10-15 12:46:25.546416+05:30
248	403	Model 550013024	t	2026-10-15 12:46:25.546795+05:30	2026-10-15 12:46:25.502832+05:30	2026-10-15 12:46:25.546795+05:30
300	467	Model 935757817	t	2026-10-26 11:18:53.065276+05:30	2026-10-26 11:18:49.405953+05:30	2026-10-26 11:18:53.065276+05:30
253	408	Other model 5556877279	t	2026-10-15 12:46:25.602407+05:30	2026-10-15 12:46:25.571481+05:30	2026-10-15 12:46:25.602407+05:30
252	407	Model 5556877279	t	2026-10-15 12:46:25.602612+05:30	2026-10-15 12:46:25.571172+05:30	2026-10-15 12:46:25.602612+05:30
251	406	Other model 555687727	t	2026-10-15 12:46:25.605968+05:30	2026-10-15 12:46:25.559964+05:30	2026-10-15 12:46:25.605968+05:30
250	405	Model 555687727	t	2026-10-15 12:46:25.606287+05:30	2026-10-15 12:46:25.559652+05:30	2026-10-15 12:46:25.606287+05:30
306	472	Model 331818519	t	2026-10-26 11:18:53.333318+05:30	2026-10-26 11:18:53.328841+05:30	2026-10-26 11:18:53.333318+05:30
304	471	Model 331818519 Updated	t	2026-10-26 11:18:53.344145+05:30	2026-10-26 11:18:53.32369+05:30	2026-10-26 11:18:53.344145+05:30
257	412	Other model B568759833	t	2026-10-15 12:46:26.007874+05:30	2026-10-15 12:46:25.701814+05:30	2026-10-15 12:46:26.007874+05:30
256	411	Model B568759833	t	2026-10-15 12:46:26.008163+05:30	2026-10-15 12:46:25.701512+05:30	2026-10-15 12:46:26.008163+05:30
255	410	Other model A568759833	t	2026-10-15 12:46:26.012574+05:30	2026-10-15 12:46:25.69077+05:30	2026-10-15 12:46:26.012574+05:30
254	409	Model A568759833	t	2026-10-15 12:46:26.012842+05:30	2026-10-15 12:46:25.690484+05:30	2026-10-15 12:46:26.012842+05:30
307	473	Renamed Model 334714621	t	2026-10-26 11:18:53.392323+05:30	2026-10-26 11:18:53.351113+05:30	2026-10-26 11:18:53.392323+05:30
261	416	Other model 420500019	t	2026-10-15 14:46:20.746404+05:30	2026-10-15 14:46:20.650325+05:30	2026-10-15 14:46:20.746404+05:30
260	415	Model 420500019	t	2026-10-15 14:46:20.747051+05:30	2026-10-15 14:46:20.649906+05:30	2026-10-15 14:46:20.747051+05:30
259	414	Other model 42050001	t	2026-10-15 14:46:20.753443+05:30	2026-10-15 14:46:20.532687+05:30	2026-10-15 14:46:20.753443+05:30
258	413	Model 42050001	t	2026-10-15 14:46:20.753693+05:30	2026-10-15 14:46:20.517791+05:30	2026-10-15 14:46:20.753693+05:30
309	476	Other model 339451324	t	2026-10-26 11:18:53.597806+05:30	2026-10-26 11:18:53.398427+05:30	2026-10-26 11:18:53.597806+05:30
308	475	Model 339451324	t	2026-10-26 11:18:53.598397+05:30	2026-10-26 11:18:53.398012+05:30	2026-10-26 11:18:53.598397+05:30
265	420	Other model 756810027	t	2026-10-15 14:46:20.948275+05:30	2026-10-15 14:46:20.925888+05:30	2026-10-15 14:46:20.948275+05:30
264	419	Model 756810027	t	2026-10-15 14:46:20.949766+05:30	2026-10-15 14:46:20.919645+05:30	2026-10-15 14:46:20.949766+05:30
263	418	Other model 75681002	t	2026-10-15 14:46:20.968501+05:30	2026-10-15 14:46:20.760634+05:30	2026-10-15 14:46:20.968501+05:30
262	417	Model 75681002	t	2026-10-15 14:46:20.968729+05:30	2026-10-15 14:46:20.760292+05:30	2026-10-15 14:46:20.968729+05:30
313	480	Other model 3642381279	t	2026-10-26 11:18:53.742988+05:30	2026-10-26 11:18:53.663571+05:30	2026-10-26 11:18:53.742988+05:30
312	479	Model 3642381279	t	2026-10-26 11:18:53.743338+05:30	2026-10-26 11:18:53.663257+05:30	2026-10-26 11:18:53.743338+05:30
269	424	Other model 8082561019	t	2026-10-15 14:46:28.220095+05:30	2026-10-15 14:46:28.165366+05:30	2026-10-15 14:46:28.220095+05:30
268	423	Model 8082561019	t	2026-10-15 14:46:28.220476+05:30	2026-10-15 14:46:28.165028+05:30	2026-10-15 14:46:28.220476+05:30
267	422	Other model 808256101	t	2026-10-15 14:46:28.226065+05:30	2026-10-15 14:46:28.102985+05:30	2026-10-15 14:46:28.226065+05:30
266	421	Model 808256101	t	2026-10-15 14:46:28.226326+05:30	2026-10-15 14:46:28.098786+05:30	2026-10-15 14:46:28.226326+05:30
311	478	Other model 364238127	t	2026-10-26 11:18:53.770335+05:30	2026-10-26 11:18:53.646454+05:30	2026-10-26 11:18:53.770335+05:30
310	477	Model 364238127	t	2026-10-26 11:18:53.770694+05:30	2026-10-26 11:18:53.646068+05:30	2026-10-26 11:18:53.770694+05:30
273	428	Other model 8230418027	t	2026-10-15 14:46:28.302749+05:30	2026-10-15 14:46:28.295693+05:30	2026-10-15 14:46:28.302749+05:30
272	427	Model 8230418027	t	2026-10-15 14:46:28.303003+05:30	2026-10-15 14:46:28.294784+05:30	2026-10-15 14:46:28.303003+05:30
271	426	Other model 823041802	t	2026-10-15 14:46:28.310602+05:30	2026-10-15 14:46:28.234201+05:30	2026-10-15 14:46:28.310602+05:30
270	425	Model 823041802	t	2026-10-15 14:46:28.310795+05:30	2026-10-15 14:46:28.233889+05:30	2026-10-15 14:46:28.310795+05:30
317	484	Other model 3773809287	t	2026-10-26 11:18:54.344393+05:30	2026-10-26 11:18:54.328204+05:30	2026-10-26 11:18:54.344393+05:30
316	483	Model 3773809287	t	2026-10-26 11:18:54.344688+05:30	2026-10-26 11:18:54.327909+05:30	2026-10-26 11:18:54.344688+05:30
277	438	Other model 3108998179	t	2026-10-15 14:47:13.212524+05:30	2026-10-15 14:47:13.149429+05:30	2026-10-15 14:47:13.212524+05:30
276	437	Model 3108998179	t	2026-10-15 14:47:13.214211+05:30	2026-10-15 14:47:13.148897+05:30	2026-10-15 14:47:13.214211+05:30
275	436	Other model 310899817	t	2026-10-15 14:47:13.218479+05:30	2026-10-15 14:47:13.114189+05:30	2026-10-15 14:47:13.218479+05:30
274	435	Model 310899817	t	2026-10-15 14:47:13.218737+05:30	2026-10-15 14:47:13.112952+05:30	2026-10-15 14:47:13.218737+05:30
315	482	Other model 377380928	t	2026-10-26 11:18:54.355989+05:30	2026-10-26 11:18:53.782717+05:30	2026-10-26 11:18:54.355989+05:30
314	481	Model 377380928	t	2026-10-26 11:18:54.356245+05:30	2026-10-26 11:18:53.7823+05:30	2026-10-26 11:18:54.356245+05:30
280	440	Model 323976619	t	2026-10-15 14:47:13.245635+05:30	2026-10-15 14:47:13.244469+05:30	2026-10-15 14:47:13.245635+05:30
278	439	Model 323976619 Updated	t	2026-10-15 14:47:13.252596+05:30	2026-10-15 14:47:13.242163+05:30	2026-10-15 14:47:13.252596+05:30
281	441	Renamed Model 325490921	t	2026-10-15 14:47:13.261984+05:30	2026-10-15 14:47:13.256935+05:30	2026-10-15 14:47:13.261984+05:30
321	488	Other model B464171434	t	2026-10-26 11:18:55.336649+05:30	2026-10-26 11:18:54.665022+05:30	2026-10-26 11:18:55.336649+05:30
320	487	Model B464171434	t	2026-10-26 11:18:55.336991+05:30	2026-10-26 11:18:54.664581+05:30	2026-10-26 11:18:55.336991+05:30
283	444	Other model 326315824	t	2026-10-15 14:47:13.307433+05:30	2026-10-15 14:47:13.265903+05:30	2026-10-15 14:47:13.307433+05:30
282	443	Model 326315824	t	2026-10-15 14:47:13.307692+05:30	2026-10-15 14:47:13.265679+05:30	2026-10-15 14:47:13.307692+05:30
319	486	Other model A464171434	t	2026-10-26 11:18:55.344645+05:30	2026-10-26 11:18:54.650237+05:30	2026-10-26 11:18:55.344645+05:30
318	485	Model A464171434	t	2026-10-26 11:18:55.344919+05:30	2026-10-26 11:18:54.649658+05:30	2026-10-26 11:18:55.344919+05:30
287	448	Other model 3317444279	t	2026-10-15 14:47:13.358459+05:30	2026-10-15 14:47:13.330755+05:30	2026-10-15 14:47:13.358459+05:30
286	447	Model 3317444279	t	2026-10-15 14:47:13.358789+05:30	2026-10-15 14:47:13.33054+05:30	2026-10-15 14:47:13.358789+05:30
285	446	Other model 331744427	t	2026-10-15 14:47:13.361951+05:30	2026-10-15 14:47:13.320523+05:30	2026-10-15 14:47:13.361951+05:30
284	445	Model 331744427	t	2026-10-15 14:47:13.362142+05:30	2026-10-15 14:47:13.320312+05:30	2026-10-15 14:47:13.362142+05:30
325	498	Other model 7589203179	t	2026-10-26 11:19:07.688688+05:30	2026-10-26 11:19:07.625732+05:30	2026-10-26 11:19:07.688688+05:30
324	497	Model 7589203179	t	2026-10-26 11:19:07.689034+05:30	2026-10-26 11:19:07.625342+05:30	2026-10-26 11:19:07.689034+05:30
291	452	Other model 3364423287	t	2026-10-15 14:47:13.429418+05:30	2026-10-15 14:47:13.423318+05:30	2026-10-15 14:47:13.429418+05:30
290	451	Model 3364423287	t	2026-10-15 14:47:13.429617+05:30	2026-10-15 14:47:13.423007+05:30	2026-10-15 14:47:13.429617+05:30
289	450	Other model 336442328	t	2026-10-15 14:47:13.436184+05:30	2026-10-15 14:47:13.367617+05:30	2026-10-15 14:47:13.436184+05:30
288	449	Model 336442328	t	2026-10-15 14:47:13.436497+05:30	2026-10-15 14:47:13.367377+05:30	2026-10-15 14:47:13.436497+05:30
323	496	Other model 758920317	t	2026-10-26 11:19:07.693478+05:30	2026-10-26 11:19:07.593548+05:30	2026-10-26 11:19:07.693478+05:30
322	495	Model 758920317	t	2026-10-26 11:19:07.69378+05:30	2026-10-26 11:19:07.592982+05:30	2026-10-26 11:19:07.69378+05:30
295	456	Other model B349158634	t	2026-10-15 14:47:13.811668+05:30	2026-10-15 14:47:13.502846+05:30	2026-10-15 14:47:13.811668+05:30
294	455	Model B349158634	t	2026-10-15 14:47:13.811865+05:30	2026-10-15 14:47:13.502531+05:30	2026-10-15 14:47:13.811865+05:30
293	454	Other model A349158634	t	2026-10-15 14:47:13.815969+05:30	2026-10-15 14:47:13.49487+05:30	2026-10-15 14:47:13.815969+05:30
292	453	Model A349158634	t	2026-10-15 14:47:13.816292+05:30	2026-10-15 14:47:13.494578+05:30	2026-10-15 14:47:13.816292+05:30
328	500	Model 771673519	t	2026-10-26 11:19:07.722685+05:30	2026-10-26 11:19:07.721427+05:30	2026-10-26 11:19:07.722685+05:30
326	499	Model 771673519 Updated	t	2026-10-26 11:19:07.729888+05:30	2026-10-26 11:19:07.719108+05:30	2026-10-26 11:19:07.729888+05:30
329	501	Renamed Model 773255521	t	2026-10-26 11:19:07.740101+05:30	2026-10-26 11:19:07.734257+05:30	2026-10-26 11:19:07.740101+05:30
331	504	Other model 774162324	t	2026-10-26 11:19:07.793406+05:30	2026-10-26 11:19:07.744705+05:30	2026-10-26 11:19:07.793406+05:30
330	503	Model 774162324	t	2026-10-26 11:19:07.793738+05:30	2026-10-26 11:19:07.744381+05:30	2026-10-26 11:19:07.793738+05:30
335	508	Other model 7803718279	t	2026-10-26 11:19:07.849029+05:30	2026-10-26 11:19:07.817046+05:30	2026-10-26 11:19:07.849029+05:30
334	507	Model 7803718279	t	2026-10-26 11:19:07.84925+05:30	2026-10-26 11:19:07.816747+05:30	2026-10-26 11:19:07.84925+05:30
333	506	Other model 780371827	t	2026-10-26 11:19:07.853564+05:30	2026-10-26 11:19:07.806884+05:30	2026-10-26 11:19:07.853564+05:30
332	505	Model 780371827	t	2026-10-26 11:19:07.853826+05:30	2026-10-26 11:19:07.806589+05:30	2026-10-26 11:19:07.853826+05:30
339	512	Other model 7860508287	t	2026-10-26 11:19:07.930083+05:30	2026-10-26 11:19:07.923266+05:30	2026-10-26 11:19:07.930083+05:30
338	511	Model 7860508287	t	2026-10-26 11:19:07.930353+05:30	2026-10-26 11:19:07.923018+05:30	2026-10-26 11:19:07.930353+05:30
337	510	Other model 786050828	t	2026-10-26 11:19:07.937788+05:30	2026-10-26 11:19:07.863836+05:30	2026-10-26 11:19:07.937788+05:30
336	509	Model 786050828	t	2026-10-26 11:19:07.938099+05:30	2026-10-26 11:19:07.86351+05:30	2026-10-26 11:19:07.938099+05:30
343	516	Other model B799598534	t	2026-10-26 11:19:08.305394+05:30	2026-10-26 11:19:08.009258+05:30	2026-10-26 11:19:08.305394+05:30
342	515	Model B799598534	t	2026-10-26 11:19:08.30572+05:30	2026-10-26 11:19:08.009012+05:30	2026-10-26 11:19:08.30572+05:30
341	514	Other model A799598534	t	2026-10-26 11:19:08.313663+05:30	2026-10-26 11:19:07.999112+05:30	2026-10-26 11:19:08.313663+05:30
340	513	Model A799598534	t	2026-10-26 11:19:08.313944+05:30	2026-10-26 11:19:07.998821+05:30	2026-10-26 11:19:08.313944+05:30
347	526	Other model 4781290179	t	2026-10-26 11:19:14.874188+05:30	2026-10-26 11:19:14.813787+05:30	2026-10-26 11:19:14.874188+05:30
346	525	Model 4781290179	t	2026-10-26 11:19:14.874617+05:30	2026-10-26 11:19:14.813405+05:30	2026-10-26 11:19:14.874617+05:30
345	524	Other model 478129017	t	2026-10-26 11:19:14.878801+05:30	2026-10-26 11:19:14.78658+05:30	2026-10-26 11:19:14.878801+05:30
344	523	Model 478129017	t	2026-10-26 11:19:14.880073+05:30	2026-10-26 11:19:14.78499+05:30	2026-10-26 11:19:14.880073+05:30
350	528	Model 490041319	t	2026-10-26 11:19:14.90695+05:30	2026-10-26 11:19:14.905666+05:30	2026-10-26 11:19:14.90695+05:30
348	527	Model 490041319 Updated	t	2026-10-26 11:19:14.912793+05:30	2026-10-26 11:19:14.902914+05:30	2026-10-26 11:19:14.912793+05:30
351	529	Renamed Model 491490721	t	2026-10-26 11:19:14.925261+05:30	2026-10-26 11:19:14.919096+05:30	2026-10-26 11:19:14.925261+05:30
353	532	Other model 492645124	t	2026-10-26 11:19:14.97695+05:30	2026-10-26 11:19:14.929689+05:30	2026-10-26 11:19:14.97695+05:30
352	531	Model 492645124	t	2026-10-26 11:19:14.97736+05:30	2026-10-26 11:19:14.929439+05:30	2026-10-26 11:19:14.97736+05:30
357	536	Other model 4988501279	t	2026-10-26 11:19:15.035765+05:30	2026-10-26 11:19:15.002421+05:30	2026-10-26 11:19:15.035765+05:30
356	535	Model 4988501279	t	2026-10-26 11:19:15.036054+05:30	2026-10-26 11:19:15.002085+05:30	2026-10-26 11:19:15.036054+05:30
355	534	Other model 498850127	t	2026-10-26 11:19:15.040301+05:30	2026-10-26 11:19:14.992033+05:30	2026-10-26 11:19:15.040301+05:30
354	533	Model 498850127	t	2026-10-26 11:19:15.040547+05:30	2026-10-26 11:19:14.99172+05:30	2026-10-26 11:19:15.040547+05:30
361	540	Other model 5043304287	t	2026-10-26 11:19:15.109668+05:30	2026-10-26 11:19:15.102743+05:30	2026-10-26 11:19:15.109668+05:30
360	539	Model 5043304287	t	2026-10-26 11:19:15.109856+05:30	2026-10-26 11:19:15.102444+05:30	2026-10-26 11:19:15.109856+05:30
359	538	Other model 504330428	t	2026-10-26 11:19:15.119179+05:30	2026-10-26 11:19:15.046068+05:30	2026-10-26 11:19:15.119179+05:30
358	537	Model 504330428	t	2026-10-26 11:19:15.119408+05:30	2026-10-26 11:19:15.045862+05:30	2026-10-26 11:19:15.119408+05:30
365	544	Other model B517270534	t	2026-10-26 11:19:15.480292+05:30	2026-10-26 11:19:15.182446+05:30	2026-10-26 11:19:15.480292+05:30
364	543	Model B517270534	t	2026-10-26 11:19:15.480499+05:30	2026-10-26 11:19:15.182239+05:30	2026-10-26 11:19:15.480499+05:30
363	542	Other model A517270534	t	2026-10-26 11:19:15.484965+05:30	2026-10-26 11:19:15.17563+05:30	2026-10-26 11:19:15.484965+05:30
362	541	Model A517270534	t	2026-10-26 11:19:15.48515+05:30	2026-10-26 11:19:15.175327+05:30	2026-10-26 11:19:15.48515+05:30
\.


--
-- Data for Name: operator_tasks; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.operator_tasks (id, user_id, model_id, maintenance_task_id, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: part_process_machines; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.part_process_machines (id, process_id, machine_id, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: part_processes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.part_processes (id, part_id, sort_order, process, program_name, drawing_no, drawing_revision_no, drawing_file, drawing_name, accuracy_id, setup_time, cycle_time, loading_time, production_time, has_sub_program, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: part_sub_programs; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.part_sub_programs (id, process_id, sort_order, name, cycle_time, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: parts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.parts (id, user_id, clientele_id, part_no, part_name, part_count, production_time, status, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: production_schedule_items; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.production_schedule_items (id, schedule_id, sort_order, schedule_date, job_id, supervisor_id, operator_id, shift_id, part_id, process_id, quantity, start_time, end_time, total_minutes, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: production_schedules; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.production_schedules (id, user_id, machine_id, schedule_type, start_date, end_date, status, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: products; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.products (id, name, code, category_id, image, description, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
1	Test Product 148465800 Updated	TC148465800	5	lathe.png	\N	t	2026-10-12 17:48:44.157782+05:30	2026-10-12 17:48:44.149268	2026-10-12 17:48:44.157782
49	Test Product 88364700 Updated	TC88364700	45	lathe.png	\N	t	2026-10-13 15:14:27.113127+05:30	2026-10-13 15:14:27.089429	2026-10-13 15:14:27.113127
4	Test Product 148465800 Updated	TC148465800	5	lathe.png	\N	t	2026-10-12 17:48:44.15966+05:30	2026-10-12 17:48:44.159117	2026-10-12 17:48:44.15966
52	Test Product 88364700 Updated	TC88364700	45	lathe.png	\N	t	2026-10-13 15:14:27.114855+05:30	2026-10-13 15:14:27.114333	2026-10-13 15:14:27.114855
6	Test Product 161014200	\N	\N	no_image_available.png	\N	t	2026-10-12 17:48:44.162273+05:30	2026-10-12 17:48:44.161869	2026-10-12 17:48:44.162273
54	Test Product 115845500	\N	\N	no_image_available.png	\N	t	2026-10-13 15:14:27.117006+05:30	2026-10-13 15:14:27.116641	2026-10-13 15:14:27.117006
7	Test Product 682313000 Updated	TC682313000	10	lathe.png	\N	t	2026-10-12 17:48:50.692503+05:30	2026-10-12 17:48:50.683849	2026-10-12 17:48:50.692503
10	Test Product 682313000 Updated	TC682313000	10	lathe.png	\N	t	2026-10-12 17:48:50.694535+05:30	2026-10-12 17:48:50.693926	2026-10-12 17:48:50.694535
12	Test Product 696127300	\N	\N	no_image_available.png	\N	t	2026-10-12 17:48:50.697607+05:30	2026-10-12 17:48:50.696914	2026-10-12 17:48:50.697607
55	Test Product 756217500 Updated	TC756217500	50	lathe.png	\N	t	2026-10-13 15:48:34.776296+05:30	2026-10-13 15:48:34.756721	2026-10-13 15:48:34.776296
58	Test Product 756217500 Updated	TC756217500	50	lathe.png	\N	t	2026-10-13 15:48:34.778468+05:30	2026-10-13 15:48:34.77759	2026-10-13 15:48:34.778468
13	Test Product 274269500 Updated	TC274269500	15	lathe.png	\N	t	2026-10-12 17:48:53.281889+05:30	2026-10-12 17:48:53.274804	2026-10-12 17:48:53.281889
16	Test Product 274269500 Updated	TC274269500	15	lathe.png	\N	t	2026-10-12 17:48:53.2832+05:30	2026-10-12 17:48:53.282777	2026-10-12 17:48:53.2832
60	Test Product 780965500	\N	\N	no_image_available.png	\N	t	2026-10-13 15:48:34.781973+05:30	2026-10-13 15:48:34.781401	2026-10-13 15:48:34.781973
18	Test Product 284189700	\N	\N	no_image_available.png	\N	t	2026-10-12 17:48:53.285268+05:30	2026-10-12 17:48:53.284917	2026-10-12 17:48:53.285268
61	Model 394910600	\N	\N	no_image_available.png	\N	t	2026-10-13 16:26:29.515733+05:30	2026-10-13 16:26:29.402377	2026-10-13 16:26:29.515733
19	Test Product 916338700 Updated	TC916338700	20	lathe.png	\N	t	2026-10-12 17:48:55.924207+05:30	2026-10-12 17:48:55.916769	2026-10-12 17:48:55.924207
22	Test Product 916338700 Updated	TC916338700	20	lathe.png	\N	t	2026-10-12 17:48:55.925796+05:30	2026-10-12 17:48:55.925295	2026-10-12 17:48:55.925796
63	Test Product 217444000 Updated	TC217444000	55	lathe.png	\N	t	2026-10-13 18:00:14.235226+05:30	2026-10-13 18:00:14.218034	2026-10-13 18:00:14.235226
24	Test Product 927046000	\N	\N	no_image_available.png	\N	t	2026-10-12 17:48:55.927792+05:30	2026-10-12 17:48:55.927456	2026-10-12 17:48:55.927792
66	Test Product 217444000 Updated	TC217444000	55	lathe.png	\N	t	2026-10-13 18:00:14.23696+05:30	2026-10-13 18:00:14.236397	2026-10-13 18:00:14.23696
25	Test Product 613950100 Updated	TC613950100	25	lathe.png	\N	t	2026-10-13 11:20:45.623118+05:30	2026-10-13 11:20:45.614442	2026-10-13 11:20:45.623118
68	Test Product 238139900	\N	\N	no_image_available.png	\N	t	2026-10-13 18:00:14.23936+05:30	2026-10-13 18:00:14.238911	2026-10-13 18:00:14.23936
28	Test Product 613950100 Updated	TC613950100	25	lathe.png	\N	t	2026-10-13 11:20:45.624731+05:30	2026-10-13 11:20:45.624358	2026-10-13 11:20:45.624731
30	Test Product 625742900	\N	\N	no_image_available.png	\N	t	2026-10-13 11:20:45.62664+05:30	2026-10-13 11:20:45.626309	2026-10-13 11:20:45.62664
69	Test Product 563547804 Updated	TC563547804	60	lathe.png	\N	t	2026-10-13 18:01:25.644518+05:30	2026-10-13 18:01:25.636366	2026-10-13 18:01:25.644518
31	Test Product 621062000 Updated	TC621062000	30	lathe.png	\N	t	2026-10-13 13:25:36.631412+05:30	2026-10-13 13:25:36.621797	2026-10-13 13:25:36.631412
72	Test Product 563547804 Updated	TC563547804	60	lathe.png	\N	t	2026-10-13 18:01:25.646254+05:30	2026-10-13 18:01:25.645699	2026-10-13 18:01:25.646254
34	Test Product 621062000 Updated	TC621062000	30	lathe.png	\N	t	2026-10-13 13:25:36.63301+05:30	2026-10-13 13:25:36.632474	2026-10-13 13:25:36.63301
36	Test Product 634745200	\N	\N	no_image_available.png	\N	t	2026-10-13 13:25:36.636254+05:30	2026-10-13 13:25:36.635623	2026-10-13 13:25:36.636254
74	Test Product 564769807	\N	\N	no_image_available.png	\N	t	2026-10-13 18:01:25.648639+05:30	2026-10-13 18:01:25.648199	2026-10-13 18:01:25.648639
37	Test Product 310985800 Updated	TC310985800	35	lathe.png	\N	t	2026-10-13 13:25:45.318253+05:30	2026-10-13 13:25:45.311748	2026-10-13 13:25:45.318253
40	Test Product 310985800 Updated	TC310985800	35	lathe.png	\N	t	2026-10-13 13:25:45.319484+05:30	2026-10-13 13:25:45.319116	2026-10-13 13:25:45.319484
75	Test Product 967484204 Updated	TC967484204	65	lathe.png	\N	t	2026-10-13 18:01:39.682794+05:30	2026-10-13 18:01:39.675698	2026-10-13 18:01:39.682794
42	Test Product 320199400	\N	\N	no_image_available.png	\N	t	2026-10-13 13:25:45.321284+05:30	2026-10-13 13:25:45.32093	2026-10-13 13:25:45.321284
78	Test Product 967484204 Updated	TC967484204	65	lathe.png	\N	t	2026-10-13 18:01:39.684141+05:30	2026-10-13 18:01:39.683687	2026-10-13 18:01:39.684141
80	Test Product 968526307	\N	\N	no_image_available.png	\N	t	2026-10-13 18:01:39.686363+05:30	2026-10-13 18:01:39.685965	2026-10-13 18:01:39.686363
43	Test Product 71778500 Updated	TC71778500	40	lathe.png	\N	t	2026-10-13 14:57:56.080716+05:30	2026-10-13 14:57:56.07259	2026-10-13 14:57:56.080716
46	Test Product 71778500 Updated	TC71778500	40	lathe.png	\N	t	2026-10-13 14:57:56.082301+05:30	2026-10-13 14:57:56.081794	2026-10-13 14:57:56.082301
48	Test Product 85704300	\N	\N	no_image_available.png	\N	t	2026-10-13 14:57:56.087222+05:30	2026-10-13 14:57:56.086616	2026-10-13 14:57:56.087222
81	Test Product 716313705 Updated	TC716313705	70	lathe.png	\N	t	2026-10-13 18:01:47.17125+05:30	2026-10-13 18:01:47.163559	2026-10-13 18:01:47.17125
84	Test Product 716313705 Updated	TC716313705	70	lathe.png	\N	t	2026-10-13 18:01:47.172804+05:30	2026-10-13 18:01:47.172338	2026-10-13 18:01:47.172804
86	Test Product 717401608	\N	\N	no_image_available.png	\N	t	2026-10-13 18:01:47.175048+05:30	2026-10-13 18:01:47.174603	2026-10-13 18:01:47.175048
87	Test Product 830472505 Updated	TC830472505	75	lathe.png	\N	t	2026-10-14 09:37:38.371076+05:30	2026-10-14 09:37:38.306327	2026-10-14 09:37:38.371076
90	Test Product 830472505 Updated	TC830472505	75	lathe.png	\N	t	2026-10-14 09:37:38.469975+05:30	2026-10-14 09:37:38.441006	2026-10-14 09:37:38.469975
92	Test Product 848256608	\N	\N	no_image_available.png	\N	t	2026-10-14 09:37:38.486421+05:30	2026-10-14 09:37:38.483381	2026-10-14 09:37:38.486421
93	Test Product 622839405 Updated	TC622839405	80	lathe.png	\N	t	2026-10-14 09:38:36.238464+05:30	2026-10-14 09:38:36.229222	2026-10-14 09:38:36.238464
96	Test Product 622839405 Updated	TC622839405	80	lathe.png	\N	t	2026-10-14 09:38:36.240119+05:30	2026-10-14 09:38:36.239547	2026-10-14 09:38:36.240119
98	Test Product 624190708	\N	\N	no_image_available.png	\N	t	2026-10-14 09:38:36.242791+05:30	2026-10-14 09:38:36.24243	2026-10-14 09:38:36.242791
99	Test Product 2889005 Updated	TC2889005	85	lathe.png	\N	t	2026-10-14 11:57:30.050063+05:30	2026-10-14 11:57:30.029754	2026-10-14 11:57:30.050063
102	Test Product 2889005 Updated	TC2889005	85	lathe.png	\N	t	2026-10-14 11:57:30.051527+05:30	2026-10-14 11:57:30.051021	2026-10-14 11:57:30.051527
104	Test Product 5291208	\N	\N	no_image_available.png	\N	t	2026-10-14 11:57:30.053887+05:30	2026-10-14 11:57:30.053403	2026-10-14 11:57:30.053887
105	Test Product 58741105 Updated	TC58741105	90	lathe.png	\N	t	2026-10-14 12:07:00.610162+05:30	2026-10-14 12:07:00.588442	2026-10-14 12:07:00.610162
108	Test Product 58741105 Updated	TC58741105	90	lathe.png	\N	t	2026-10-14 12:07:00.613363+05:30	2026-10-14 12:07:00.612591	2026-10-14 12:07:00.613363
110	Test Product 61540908	\N	\N	no_image_available.png	\N	t	2026-10-14 12:07:00.616895+05:30	2026-10-14 12:07:00.616419	2026-10-14 12:07:00.616895
111	Test Product 886809705 Updated	TC886809705	95	lathe.png	\N	t	2026-10-14 12:41:48.887902+05:30	2026-10-14 12:41:48.868843	2026-10-14 12:41:48.887902
114	Test Product 886809705 Updated	TC886809705	95	lathe.png	\N	t	2026-10-14 12:41:48.890674+05:30	2026-10-14 12:41:48.889848	2026-10-14 12:41:48.890674
116	Test Product 889314108	\N	\N	no_image_available.png	\N	t	2026-10-14 12:41:48.895313+05:30	2026-10-14 12:41:48.894464	2026-10-14 12:41:48.895313
117	Test Product 833006005 Updated	TC833006005	100	lathe.png	\N	t	2026-10-14 16:09:28.349827+05:30	2026-10-14 16:09:28.330848	2026-10-14 16:09:28.349827
120	Test Product 833006005 Updated	TC833006005	100	lathe.png	\N	t	2026-10-14 16:09:28.352919+05:30	2026-10-14 16:09:28.35247	2026-10-14 16:09:28.352919
122	Test Product 835559408	\N	\N	no_image_available.png	\N	t	2026-10-14 16:09:28.356814+05:30	2026-10-14 16:09:28.356408	2026-10-14 16:09:28.356814
123	Test Product 756506205 Updated	TC756506205	105	lathe.png	\N	t	2026-10-15 10:20:47.591207+05:30	2026-10-15 10:20:47.566008	2026-10-15 10:20:47.591207
126	Test Product 756506205 Updated	TC756506205	105	lathe.png	\N	t	2026-10-15 10:20:47.5929+05:30	2026-10-15 10:20:47.592376	2026-10-15 10:20:47.5929
128	Test Product 759514408	\N	\N	no_image_available.png	\N	t	2026-10-15 10:20:47.596842+05:30	2026-10-15 10:20:47.596428	2026-10-15 10:20:47.596842
129	Test Product 564587305 Updated	TC564587305	110	lathe.png	\N	t	2026-10-15 12:22:15.683674+05:30	2026-10-15 12:22:15.646487	2026-10-15 12:22:15.683674
132	Test Product 564587305 Updated	TC564587305	110	lathe.png	\N	t	2026-10-15 12:22:15.688941+05:30	2026-10-15 12:22:15.68781	2026-10-15 12:22:15.688941
134	Test Product 569178808	\N	\N	no_image_available.png	\N	t	2026-10-15 12:22:15.693898+05:30	2026-10-15 12:22:15.692416	2026-10-15 12:22:15.693898
135	Test Product 679926205 Updated	TC679926205	115	lathe.png	\N	t	2026-10-15 12:22:26.80849+05:30	2026-10-15 12:22:26.799954	2026-10-15 12:22:26.80849
138	Test Product 679926205 Updated	TC679926205	115	lathe.png	\N	t	2026-10-15 12:22:26.810292+05:30	2026-10-15 12:22:26.80962	2026-10-15 12:22:26.810292
140	Test Product 681197808	\N	\N	no_image_available.png	\N	t	2026-10-15 12:22:26.8131+05:30	2026-10-15 12:22:26.812502	2026-10-15 12:22:26.8131
141	Test Product 524800305 Updated	TC524800305	120	lathe.png	\N	t	2026-10-15 12:46:25.258426+05:30	2026-10-15 12:46:25.248793	2026-10-15 12:46:25.258426
144	Test Product 524800305 Updated	TC524800305	120	lathe.png	\N	t	2026-10-15 12:46:25.260199+05:30	2026-10-15 12:46:25.259508	2026-10-15 12:46:25.260199
146	Test Product 526316008	\N	\N	no_image_available.png	\N	t	2026-10-15 12:46:25.264374+05:30	2026-10-15 12:46:25.263894	2026-10-15 12:46:25.264374
147	Test Product 306001305 Updated	TC306001305	125	lathe.png	\N	t	2026-10-15 14:47:13.06981+05:30	2026-10-15 14:47:13.060848	2026-10-15 14:47:13.06981
150	Test Product 306001305 Updated	TC306001305	125	lathe.png	\N	t	2026-10-15 14:47:13.07141+05:30	2026-10-15 14:47:13.070817	2026-10-15 14:47:13.07141
152	Test Product 307326108	\N	\N	no_image_available.png	\N	t	2026-10-15 14:47:13.074645+05:30	2026-10-15 14:47:13.074144	2026-10-15 14:47:13.074645
153	Test Product 806553805 Updated	TC806553805	130	lathe.png	\N	t	2026-10-26 11:18:48.337476+05:30	2026-10-26 11:18:48.067381	2026-10-26 11:18:48.337476
156	Test Product 806553805 Updated	TC806553805	130	lathe.png	\N	t	2026-10-26 11:18:48.339933+05:30	2026-10-26 11:18:48.339119	2026-10-26 11:18:48.339933
158	Test Product 851803008	\N	\N	no_image_available.png	\N	t	2026-10-26 11:18:48.562138+05:30	2026-10-26 11:18:48.518967	2026-10-26 11:18:48.562138
159	Test Product 753861105 Updated	TC753861105	135	lathe.png	\N	t	2026-10-26 11:19:07.549946+05:30	2026-10-26 11:19:07.539315	2026-10-26 11:19:07.549946
162	Test Product 753861105 Updated	TC753861105	135	lathe.png	\N	t	2026-10-26 11:19:07.551937+05:30	2026-10-26 11:19:07.551278	2026-10-26 11:19:07.551937
164	Test Product 755348208	\N	\N	no_image_available.png	\N	t	2026-10-26 11:19:07.554696+05:30	2026-10-26 11:19:07.554219	2026-10-26 11:19:07.554696
165	Test Product 473554305 Updated	TC473554305	140	lathe.png	\N	t	2026-10-26 11:19:14.743801+05:30	2026-10-26 11:19:14.736114	2026-10-26 11:19:14.743801
168	Test Product 473554305 Updated	TC473554305	140	lathe.png	\N	t	2026-10-26 11:19:14.745794+05:30	2026-10-26 11:19:14.744999	2026-10-26 11:19:14.745794
170	Test Product 474712908	\N	\N	no_image_available.png	\N	t	2026-10-26 11:19:14.748048+05:30	2026-10-26 11:19:14.747633	2026-10-26 11:19:14.748048
\.


--
-- Data for Name: roles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.roles (id, name, description, created_at) FROM stdin;
1	superadmin	Full access to all resources including brands, controllers, products	2026-10-13 17:24:43.756387
2	admin	Can manage controllers and products, cannot manage brands	2026-10-13 17:24:43.756387
3	supervisor	Supervisor with management permissions	2026-10-13 18:13:08.543149
4	operator	Machine operator	2026-10-13 18:13:08.543149
5	customer	Customer with limited access	2026-10-13 18:13:08.543149
6	qc	Quality control staff	2026-10-13 18:13:08.543149
7	shop_head	Shop head/manager	2026-10-13 18:13:08.543149
\.


--
-- Data for Name: shifts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.shifts (id, user_id, name, shift_type, start_time, end_time, working_days, status, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: states; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.states (id, country_id, name, code, created_at) FROM stdin;
1	1	Gujarat	GJ	2026-10-12 10:38:40.418244
2	1	Maharashtra	MH	2026-10-12 10:38:40.418244
3	1	Karnataka	KA	2026-10-12 10:38:40.418244
4	2	California	CA	2026-10-12 10:38:40.418244
\.


--
-- Data for Name: user_cell; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_cell (id, user_id, user_line_id, name, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_city; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_city (id, user_id, user_state_id, name, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_country; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_country (id, user_id, name, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_filters; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_filters (id, user_id, filter_name, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_line; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_line (id, user_id, user_shop_id, name, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_location; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_location (id, user_id, name, is_deleted, deleted_at, created_at, updated_at, branch_id) FROM stdin;
\.


--
-- Data for Name: user_machine_access; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_machine_access (id, user_id, machine_id, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_machine_filters; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_machine_filters (id, user_id, user_country_id, user_state_id, user_city_id, branch_id, user_location_id, user_shop_id, user_line_id, all_machines, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_machines; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_machines (id, user_id, machine_id, assigned_at, is_deleted, deleted_at) FROM stdin;
\.


--
-- Data for Name: user_profiles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_profiles (id, user_id, designation, grade, birth_date, joining_date, blood_group, profile_picture, contact_person, contact_phone, theme, timezone, language, start_day_time, is_deleted, deleted_at, created_at, updated_at, filters) FROM stdin;
\.


--
-- Data for Name: user_shop; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_shop (id, user_id, user_location_id, name, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_state; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_state (id, user_id, user_country_id, name, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_supervisor; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_supervisor (id, user_id, user_cell_id, name, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.users (id, username, email, password, first_name, last_name, mobile, role_id, branch_id, company_id, status, is_deleted, deleted_at, created_at, updated_at) FROM stdin;
\.


--
-- Name: bgw_job_id_seq; Type: SEQUENCE SET; Schema: _timescaledb_catalog; Owner: postgres
--

SELECT pg_catalog.setval('_timescaledb_catalog.bgw_job_id_seq', 1005, true);


--
-- Name: chunk_column_stats_id_seq; Type: SEQUENCE SET; Schema: _timescaledb_catalog; Owner: postgres
--

SELECT pg_catalog.setval('_timescaledb_catalog.chunk_column_stats_id_seq', 1, false);


--
-- Name: chunk_id_seq; Type: SEQUENCE SET; Schema: _timescaledb_catalog; Owner: postgres
--

SELECT pg_catalog.setval('_timescaledb_catalog.chunk_id_seq', 3, true);


--
-- Name: dimension_id_seq; Type: SEQUENCE SET; Schema: _timescaledb_catalog; Owner: postgres
--

SELECT pg_catalog.setval('_timescaledb_catalog.dimension_id_seq', 4, true);


--
-- Name: dimension_slice_id_seq; Type: SEQUENCE SET; Schema: _timescaledb_catalog; Owner: postgres
--

SELECT pg_catalog.setval('_timescaledb_catalog.dimension_slice_id_seq', 3, true);


--
-- Name: hypertable_id_seq; Type: SEQUENCE SET; Schema: _timescaledb_catalog; Owner: postgres
--

SELECT pg_catalog.setval('_timescaledb_catalog.hypertable_id_seq', 4, true);


--
-- Name: addresses_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.addresses_id_seq', 1, false);


--
-- Name: auth_tokens_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.auth_tokens_id_seq', 1, false);


--
-- Name: branches_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.branches_id_seq', 1, false);


--
-- Name: brands_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.brands_id_seq', 553, true);


--
-- Name: breaks_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.breaks_id_seq', 1, false);


--
-- Name: categories_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.categories_id_seq', 140, true);


--
-- Name: category_machines_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.category_machines_id_seq', 1, false);


--
-- Name: clienteles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.clienteles_id_seq', 1, false);


--
-- Name: cnc_variable_addresses_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cnc_variable_addresses_id_seq', 278, true);


--
-- Name: company_profiles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.company_profiles_id_seq', 1, false);


--
-- Name: controller_products_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.controller_products_id_seq', 1, false);


--
-- Name: controllers_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.controllers_id_seq', 544, true);


--
-- Name: countries_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.countries_id_seq', 246, true);


--
-- Name: downtime_reasons_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.downtime_reasons_id_seq', 1, false);


--
-- Name: holidays_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.holidays_id_seq', 1, false);


--
-- Name: idle_reasons_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.idle_reasons_id_seq', 1, false);


--
-- Name: licence_keys_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.licence_keys_id_seq', 1, false);


--
-- Name: machine_accuracies_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.machine_accuracies_id_seq', 3, true);


--
-- Name: machine_cycles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.machine_cycles_id_seq', 1, false);


--
-- Name: machine_events_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.machine_events_id_seq', 1, false);


--
-- Name: machine_mode_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.machine_mode_log_id_seq', 1, false);


--
-- Name: machine_mode_reasons_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.machine_mode_reasons_id_seq', 1, false);


--
-- Name: machines_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.machines_id_seq', 1, false);


--
-- Name: maintenance_tasks_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.maintenance_tasks_id_seq', 15, true);


--
-- Name: models_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.models_id_seq', 365, true);


--
-- Name: operator_tasks_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.operator_tasks_id_seq', 1, false);


--
-- Name: part_process_machines_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.part_process_machines_id_seq', 1, false);


--
-- Name: part_processes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.part_processes_id_seq', 1, false);


--
-- Name: part_sub_programs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.part_sub_programs_id_seq', 1, false);


--
-- Name: parts_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.parts_id_seq', 1, false);


--
-- Name: production_schedule_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.production_schedule_items_id_seq', 1, false);


--
-- Name: production_schedules_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.production_schedules_id_seq', 1, false);


--
-- Name: products_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.products_id_seq', 170, true);


--
-- Name: roles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.roles_id_seq', 8, true);


--
-- Name: shifts_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.shifts_id_seq', 1, false);


--
-- Name: states_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.states_id_seq', 4124, true);


--
-- Name: user_cell_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_cell_id_seq', 1, false);


--
-- Name: user_city_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_city_id_seq', 1, false);


--
-- Name: user_country_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_country_id_seq', 1, false);


--
-- Name: user_filters_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_filters_id_seq', 1, false);


--
-- Name: user_line_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_line_id_seq', 1, false);


--
-- Name: user_location_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_location_id_seq', 1, false);


--
-- Name: user_machine_access_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_machine_access_id_seq', 1, false);


--
-- Name: user_machine_filters_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_machine_filters_id_seq', 1, false);


--
-- Name: user_machines_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_machines_id_seq', 1, false);


--
-- Name: user_profiles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_profiles_id_seq', 1, false);


--
-- Name: user_shop_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_shop_id_seq', 1, false);


--
-- Name: user_state_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_state_id_seq', 1, false);


--
-- Name: user_supervisor_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_supervisor_id_seq', 1, false);


--
-- Name: users_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.users_id_seq', 1, false);


--
-- Name: addresses addresses_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.addresses
    ADD CONSTRAINT addresses_pkey PRIMARY KEY (id);


--
-- Name: auth_tokens auth_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.auth_tokens
    ADD CONSTRAINT auth_tokens_pkey PRIMARY KEY (id);


--
-- Name: auth_tokens auth_tokens_token_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.auth_tokens
    ADD CONSTRAINT auth_tokens_token_key UNIQUE (token);


--
-- Name: branches branches_code_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.branches
    ADD CONSTRAINT branches_code_key UNIQUE (code);


--
-- Name: branches branches_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.branches
    ADD CONSTRAINT branches_pkey PRIMARY KEY (id);


--
-- Name: brands brands_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.brands
    ADD CONSTRAINT brands_pkey PRIMARY KEY (id);


--
-- Name: breaks breaks_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.breaks
    ADD CONSTRAINT breaks_pkey PRIMARY KEY (id);


--
-- Name: categories categories_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_pkey PRIMARY KEY (id);


--
-- Name: category_machines category_machines_category_id_machine_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.category_machines
    ADD CONSTRAINT category_machines_category_id_machine_id_key UNIQUE (category_id, machine_id);


--
-- Name: category_machines category_machines_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.category_machines
    ADD CONSTRAINT category_machines_pkey PRIMARY KEY (id);


--
-- Name: clienteles clienteles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clienteles
    ADD CONSTRAINT clienteles_pkey PRIMARY KEY (id);


--
-- Name: cnc_variable_addresses cnc_variable_addresses_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cnc_variable_addresses
    ADD CONSTRAINT cnc_variable_addresses_pkey PRIMARY KEY (id);


--
-- Name: cnc_variables cnc_variables_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cnc_variables
    ADD CONSTRAINT cnc_variables_pkey PRIMARY KEY (id);


--
-- Name: company_profiles company_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.company_profiles
    ADD CONSTRAINT company_profiles_pkey PRIMARY KEY (id);


--
-- Name: company_profiles company_profiles_user_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.company_profiles
    ADD CONSTRAINT company_profiles_user_id_key UNIQUE (user_id);


--
-- Name: controller_products controller_products_controller_id_product_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.controller_products
    ADD CONSTRAINT controller_products_controller_id_product_id_key UNIQUE (controller_id, product_id);


--
-- Name: controller_products controller_products_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.controller_products
    ADD CONSTRAINT controller_products_pkey PRIMARY KEY (id);


--
-- Name: controllers controllers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.controllers
    ADD CONSTRAINT controllers_pkey PRIMARY KEY (id);


--
-- Name: countries countries_code_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.countries
    ADD CONSTRAINT countries_code_key UNIQUE (code);


--
-- Name: countries countries_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.countries
    ADD CONSTRAINT countries_pkey PRIMARY KEY (id);


--
-- Name: downtime_reasons downtime_reasons_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.downtime_reasons
    ADD CONSTRAINT downtime_reasons_pkey PRIMARY KEY (id);


--
-- Name: holidays holidays_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.holidays
    ADD CONSTRAINT holidays_pkey PRIMARY KEY (id);


--
-- Name: idle_reasons idle_reasons_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.idle_reasons
    ADD CONSTRAINT idle_reasons_pkey PRIMARY KEY (id);


--
-- Name: licence_keys licence_keys_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.licence_keys
    ADD CONSTRAINT licence_keys_pkey PRIMARY KEY (id);


--
-- Name: machine_accuracies machine_accuracies_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_accuracies
    ADD CONSTRAINT machine_accuracies_pkey PRIMARY KEY (id);


--
-- Name: machine_cycles machine_cycles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_cycles
    ADD CONSTRAINT machine_cycles_pkey PRIMARY KEY (id);


--
-- Name: machine_events machine_events_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_events
    ADD CONSTRAINT machine_events_pkey PRIMARY KEY (id);


--
-- Name: machine_live_status machine_live_status_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_live_status
    ADD CONSTRAINT machine_live_status_pkey PRIMARY KEY (machine_id);


--
-- Name: machine_mode_log machine_mode_log_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_mode_log
    ADD CONSTRAINT machine_mode_log_pkey PRIMARY KEY (id);


--
-- Name: machine_mode_reasons machine_mode_reasons_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_mode_reasons
    ADD CONSTRAINT machine_mode_reasons_pkey PRIMARY KEY (id);


--
-- Name: machine_modes machine_modes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_modes
    ADD CONSTRAINT machine_modes_pkey PRIMARY KEY (id);


--
-- Name: machine_variable_values machine_variable_values_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_variable_values
    ADD CONSTRAINT machine_variable_values_pkey PRIMARY KEY (machine_id, variable_id);


--
-- Name: machine_variables machine_variables_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_variables
    ADD CONSTRAINT machine_variables_pkey PRIMARY KEY (machine_id, id);


--
-- Name: machines machines_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_pkey PRIMARY KEY (id);


--
-- Name: maintenance_tasks maintenance_tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.maintenance_tasks
    ADD CONSTRAINT maintenance_tasks_pkey PRIMARY KEY (id);


--
-- Name: models models_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.models
    ADD CONSTRAINT models_pkey PRIMARY KEY (id);


--
-- Name: operator_tasks operator_tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.operator_tasks
    ADD CONSTRAINT operator_tasks_pkey PRIMARY KEY (id);


--
-- Name: part_process_machines part_process_machines_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.part_process_machines
    ADD CONSTRAINT part_process_machines_pkey PRIMARY KEY (id);


--
-- Name: part_process_machines part_process_machines_process_machine_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.part_process_machines
    ADD CONSTRAINT part_process_machines_process_machine_key UNIQUE (process_id, machine_id);


--
-- Name: part_processes part_processes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.part_processes
    ADD CONSTRAINT part_processes_pkey PRIMARY KEY (id);


--
-- Name: part_sub_programs part_sub_programs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.part_sub_programs
    ADD CONSTRAINT part_sub_programs_pkey PRIMARY KEY (id);


--
-- Name: parts parts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.parts
    ADD CONSTRAINT parts_pkey PRIMARY KEY (id);


--
-- Name: production_schedule_items production_schedule_items_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.production_schedule_items
    ADD CONSTRAINT production_schedule_items_pkey PRIMARY KEY (id);


--
-- Name: production_schedules production_schedules_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.production_schedules
    ADD CONSTRAINT production_schedules_pkey PRIMARY KEY (id);


--
-- Name: products products_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_pkey PRIMARY KEY (id);


--
-- Name: roles roles_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_name_key UNIQUE (name);


--
-- Name: roles roles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (id);


--
-- Name: shifts shifts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.shifts
    ADD CONSTRAINT shifts_pkey PRIMARY KEY (id);


--
-- Name: states states_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.states
    ADD CONSTRAINT states_pkey PRIMARY KEY (id);


--
-- Name: user_cell user_cell_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_cell
    ADD CONSTRAINT user_cell_pkey PRIMARY KEY (id);


--
-- Name: user_city user_city_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_city
    ADD CONSTRAINT user_city_pkey PRIMARY KEY (id);


--
-- Name: user_country user_country_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_country
    ADD CONSTRAINT user_country_pkey PRIMARY KEY (id);


--
-- Name: user_filters user_filters_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_filters
    ADD CONSTRAINT user_filters_pkey PRIMARY KEY (id);


--
-- Name: user_line user_line_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_line
    ADD CONSTRAINT user_line_pkey PRIMARY KEY (id);


--
-- Name: user_location user_location_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_location
    ADD CONSTRAINT user_location_pkey PRIMARY KEY (id);


--
-- Name: user_machine_access user_machine_access_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_access
    ADD CONSTRAINT user_machine_access_pkey PRIMARY KEY (id);


--
-- Name: user_machine_access user_machine_access_user_machine_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_access
    ADD CONSTRAINT user_machine_access_user_machine_key UNIQUE (user_id, machine_id);


--
-- Name: user_machine_filters user_machine_filters_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_filters
    ADD CONSTRAINT user_machine_filters_pkey PRIMARY KEY (id);


--
-- Name: user_machines user_machines_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machines
    ADD CONSTRAINT user_machines_pkey PRIMARY KEY (id);


--
-- Name: user_machines user_machines_user_id_machine_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machines
    ADD CONSTRAINT user_machines_user_id_machine_id_key UNIQUE (user_id, machine_id);


--
-- Name: user_profiles user_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_profiles
    ADD CONSTRAINT user_profiles_pkey PRIMARY KEY (id);


--
-- Name: user_profiles user_profiles_user_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_profiles
    ADD CONSTRAINT user_profiles_user_id_key UNIQUE (user_id);


--
-- Name: user_shop user_shop_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_shop
    ADD CONSTRAINT user_shop_pkey PRIMARY KEY (id);


--
-- Name: user_state user_state_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_state
    ADD CONSTRAINT user_state_pkey PRIMARY KEY (id);


--
-- Name: user_supervisor user_supervisor_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_supervisor
    ADD CONSTRAINT user_supervisor_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: brands_code_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX brands_code_key ON public.brands USING btree (code) WHERE (is_deleted = false);


--
-- Name: brands_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX brands_name_key ON public.brands USING btree (name) WHERE (is_deleted = false);


--
-- Name: breaks_user_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX breaks_user_name_key ON public.breaks USING btree (user_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: categories_code_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX categories_code_key ON public.categories USING btree (code) WHERE (is_deleted = false);


--
-- Name: categories_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX categories_name_key ON public.categories USING btree (name) WHERE (is_deleted = false);


--
-- Name: clienteles_user_client_code_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX clienteles_user_client_code_key ON public.clienteles USING btree (user_id, lower((client_code)::text)) WHERE (is_deleted = false);


--
-- Name: cnc_variable_addresses_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX cnc_variable_addresses_key ON public.cnc_variable_addresses USING btree (variable_id, cnc_engine, COALESCE((controller_version_type)::integer, 0), source) WHERE (is_deleted = false);


--
-- Name: cnc_variables_code_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX cnc_variables_code_key ON public.cnc_variables USING btree (lower((code)::text)) WHERE (is_deleted = false);


--
-- Name: controllers_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX controllers_name_key ON public.controllers USING btree (brand_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: downtime_reasons_user_reason_code_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX downtime_reasons_user_reason_code_key ON public.downtime_reasons USING btree (user_id, lower((reason_code)::text)) WHERE ((is_deleted = false) AND (reason_code IS NOT NULL));


--
-- Name: downtime_reasons_user_reason_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX downtime_reasons_user_reason_key ON public.downtime_reasons USING btree (user_id, lower((reason)::text)) WHERE (is_deleted = false);


--
-- Name: holidays_user_name_date_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX holidays_user_name_date_key ON public.holidays USING btree (user_id, lower((name)::text), start_date) WHERE (((holiday_type)::text = 'holiday'::text) AND (is_deleted = false));


--
-- Name: holidays_user_week_day_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX holidays_user_week_day_key ON public.holidays USING btree (user_id, week_day) WHERE (((holiday_type)::text = 'week_off'::text) AND (is_deleted = false));


--
-- Name: idle_reasons_user_reason_code_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX idle_reasons_user_reason_code_key ON public.idle_reasons USING btree (user_id, lower((reason_code)::text)) WHERE ((is_deleted = false) AND (reason_code IS NOT NULL));


--
-- Name: idle_reasons_user_reason_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX idle_reasons_user_reason_key ON public.idle_reasons USING btree (user_id, lower((reason)::text)) WHERE (is_deleted = false);


--
-- Name: idx_addresses_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_addresses_is_deleted ON public.addresses USING btree (is_deleted);


--
-- Name: idx_addresses_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_addresses_user_id ON public.addresses USING btree (user_id);


--
-- Name: idx_auth_tokens_expires_at; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_auth_tokens_expires_at ON public.auth_tokens USING btree (expires_at);


--
-- Name: idx_auth_tokens_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_auth_tokens_is_deleted ON public.auth_tokens USING btree (is_deleted);


--
-- Name: idx_auth_tokens_live_token; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_auth_tokens_live_token ON public.auth_tokens USING btree (token) WHERE (is_deleted = false);


--
-- Name: idx_auth_tokens_token; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_auth_tokens_token ON public.auth_tokens USING btree (token);


--
-- Name: idx_auth_tokens_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_auth_tokens_user_id ON public.auth_tokens USING btree (user_id);


--
-- Name: idx_auth_tokens_user_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_auth_tokens_user_status ON public.auth_tokens USING btree (user_id, status) WHERE ((token_type)::text = 'session'::text);


--
-- Name: idx_branches_user_city_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_branches_user_city_id ON public.branches USING btree (user_city_id);


--
-- Name: idx_brands_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_brands_is_deleted ON public.brands USING btree (is_deleted);


--
-- Name: idx_breaks_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_breaks_is_deleted ON public.breaks USING btree (is_deleted);


--
-- Name: idx_breaks_shift_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_breaks_shift_id ON public.breaks USING btree (shift_id);


--
-- Name: idx_breaks_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_breaks_user_id ON public.breaks USING btree (user_id);


--
-- Name: idx_categories_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_categories_is_deleted ON public.categories USING btree (is_deleted);


--
-- Name: idx_category_machines_category_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_category_machines_category_id ON public.category_machines USING btree (category_id);


--
-- Name: idx_category_machines_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_category_machines_is_deleted ON public.category_machines USING btree (is_deleted);


--
-- Name: idx_category_machines_machine_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_category_machines_machine_id ON public.category_machines USING btree (machine_id);


--
-- Name: idx_clienteles_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_clienteles_is_deleted ON public.clienteles USING btree (is_deleted);


--
-- Name: idx_clienteles_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_clienteles_user_id ON public.clienteles USING btree (user_id);


--
-- Name: idx_cnc_variable_addresses_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_cnc_variable_addresses_is_deleted ON public.cnc_variable_addresses USING btree (is_deleted);


--
-- Name: idx_cnc_variables_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_cnc_variables_is_deleted ON public.cnc_variables USING btree (is_deleted);


--
-- Name: idx_company_profiles_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_company_profiles_is_deleted ON public.company_profiles USING btree (is_deleted);


--
-- Name: idx_company_profiles_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_company_profiles_user_id ON public.company_profiles USING btree (user_id);


--
-- Name: idx_controller_products_controller_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_controller_products_controller_id ON public.controller_products USING btree (controller_id);


--
-- Name: idx_controller_products_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_controller_products_is_deleted ON public.controller_products USING btree (is_deleted);


--
-- Name: idx_controller_products_product_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_controller_products_product_id ON public.controller_products USING btree (product_id);


--
-- Name: idx_controllers_brand_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_controllers_brand_id ON public.controllers USING btree (brand_id);


--
-- Name: idx_controllers_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_controllers_is_deleted ON public.controllers USING btree (is_deleted);


--
-- Name: idx_downtime_reasons_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_downtime_reasons_is_deleted ON public.downtime_reasons USING btree (is_deleted);


--
-- Name: idx_downtime_reasons_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_downtime_reasons_user_id ON public.downtime_reasons USING btree (user_id);


--
-- Name: idx_holidays_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_holidays_is_deleted ON public.holidays USING btree (is_deleted);


--
-- Name: idx_holidays_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_holidays_user_id ON public.holidays USING btree (user_id);


--
-- Name: idx_idle_reasons_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_idle_reasons_is_deleted ON public.idle_reasons USING btree (is_deleted);


--
-- Name: idx_idle_reasons_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_idle_reasons_user_id ON public.idle_reasons USING btree (user_id);


--
-- Name: idx_licence_keys_expires_on; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_licence_keys_expires_on ON public.licence_keys USING btree (expires_on);


--
-- Name: idx_licence_keys_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_licence_keys_is_deleted ON public.licence_keys USING btree (is_deleted);


--
-- Name: idx_licence_keys_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_licence_keys_user_id ON public.licence_keys USING btree (user_id);


--
-- Name: idx_machine_cycles_machine_started; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machine_cycles_machine_started ON public.machine_cycles USING btree (machine_id, started_at DESC);


--
-- Name: idx_machine_cycles_schedule_item; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machine_cycles_schedule_item ON public.machine_cycles USING btree (schedule_item_id) WHERE (schedule_item_id IS NOT NULL);


--
-- Name: idx_machine_events_machine_created; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machine_events_machine_created ON public.machine_events USING btree (machine_id, created_at DESC);


--
-- Name: idx_machine_events_type_created; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machine_events_type_created ON public.machine_events USING btree (event_type, created_at DESC);


--
-- Name: idx_machine_mode_log_machine_started; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machine_mode_log_machine_started ON public.machine_mode_log USING btree (machine_id, started_at DESC);


--
-- Name: idx_machine_mode_reasons_mode_log; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machine_mode_reasons_mode_log ON public.machine_mode_reasons USING btree (mode_log_id, started_at) WHERE (is_deleted = false);


--
-- Name: idx_machines_branch_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_branch_id ON public.machines USING btree (branch_id) WHERE (is_deleted = false);


--
-- Name: idx_machines_brand_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_brand_id ON public.machines USING btree (brand_id);


--
-- Name: idx_machines_controller_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_controller_id ON public.machines USING btree (controller_id);


--
-- Name: idx_machines_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_is_deleted ON public.machines USING btree (is_deleted);


--
-- Name: idx_machines_line_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_line_id ON public.machines USING btree (line_id) WHERE (is_deleted = false);


--
-- Name: idx_machines_model_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_model_id ON public.machines USING btree (model_id);


--
-- Name: idx_machines_online_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_online_status ON public.machines USING btree (online_status);


--
-- Name: idx_machines_product_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_product_id ON public.machines USING btree (product_id);


--
-- Name: idx_machines_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_status ON public.machines USING btree (status);


--
-- Name: idx_machines_user_cell_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_user_cell_id ON public.machines USING btree (user_cell_id) WHERE (is_deleted = false);


--
-- Name: idx_machines_user_city_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_user_city_id ON public.machines USING btree (user_city_id) WHERE (is_deleted = false);


--
-- Name: idx_machines_user_country_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_user_country_id ON public.machines USING btree (user_country_id) WHERE (is_deleted = false);


--
-- Name: idx_machines_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_user_id ON public.machines USING btree (user_id);


--
-- Name: idx_machines_user_location_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_user_location_id ON public.machines USING btree (user_location_id) WHERE (is_deleted = false);


--
-- Name: idx_machines_user_shop_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_user_shop_id ON public.machines USING btree (user_shop_id) WHERE (is_deleted = false);


--
-- Name: idx_machines_user_state_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_user_state_id ON public.machines USING btree (user_state_id) WHERE (is_deleted = false);


--
-- Name: idx_machines_user_supervisor_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_machines_user_supervisor_id ON public.machines USING btree (user_supervisor_id) WHERE (is_deleted = false);


--
-- Name: idx_models_controller_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_models_controller_id ON public.models USING btree (controller_id);


--
-- Name: idx_operator_tasks_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_operator_tasks_user ON public.operator_tasks USING btree (user_id) WHERE (is_deleted = false);


--
-- Name: idx_part_process_machines_machine_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_part_process_machines_machine_id ON public.part_process_machines USING btree (machine_id);


--
-- Name: idx_part_processes_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_part_processes_is_deleted ON public.part_processes USING btree (is_deleted);


--
-- Name: idx_part_processes_part_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_part_processes_part_id ON public.part_processes USING btree (part_id);


--
-- Name: idx_part_sub_programs_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_part_sub_programs_is_deleted ON public.part_sub_programs USING btree (is_deleted);


--
-- Name: idx_part_sub_programs_process_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_part_sub_programs_process_id ON public.part_sub_programs USING btree (process_id);


--
-- Name: idx_parts_clientele_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_parts_clientele_id ON public.parts USING btree (clientele_id);


--
-- Name: idx_parts_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_parts_is_deleted ON public.parts USING btree (is_deleted);


--
-- Name: idx_parts_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_parts_user_id ON public.parts USING btree (user_id);


--
-- Name: idx_production_schedule_items_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_production_schedule_items_is_deleted ON public.production_schedule_items USING btree (is_deleted);


--
-- Name: idx_production_schedule_items_schedule_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_production_schedule_items_schedule_id ON public.production_schedule_items USING btree (schedule_id);


--
-- Name: idx_production_schedules_machine_dates; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_production_schedules_machine_dates ON public.production_schedules USING btree (machine_id, start_date, end_date) WHERE (is_deleted = false);


--
-- Name: idx_production_schedules_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_production_schedules_user_id ON public.production_schedules USING btree (user_id);


--
-- Name: idx_products_category_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_products_category_id ON public.products USING btree (category_id);


--
-- Name: idx_products_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_products_is_deleted ON public.products USING btree (is_deleted);


--
-- Name: idx_shifts_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_shifts_is_deleted ON public.shifts USING btree (is_deleted);


--
-- Name: idx_shifts_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_shifts_user_id ON public.shifts USING btree (user_id);


--
-- Name: idx_user_cell_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_cell_is_deleted ON public.user_cell USING btree (is_deleted);


--
-- Name: idx_user_cell_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_cell_user_id ON public.user_cell USING btree (user_id);


--
-- Name: idx_user_cell_user_line_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_cell_user_line_id ON public.user_cell USING btree (user_line_id);


--
-- Name: idx_user_city_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_city_is_deleted ON public.user_city USING btree (is_deleted);


--
-- Name: idx_user_city_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_city_user_id ON public.user_city USING btree (user_id);


--
-- Name: idx_user_city_user_state_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_city_user_state_id ON public.user_city USING btree (user_state_id);


--
-- Name: idx_user_country_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_country_is_deleted ON public.user_country USING btree (is_deleted);


--
-- Name: idx_user_country_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_country_user_id ON public.user_country USING btree (user_id);


--
-- Name: idx_user_filters_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_filters_is_deleted ON public.user_filters USING btree (is_deleted);


--
-- Name: idx_user_filters_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_filters_user_id ON public.user_filters USING btree (user_id);


--
-- Name: idx_user_line_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_line_is_deleted ON public.user_line USING btree (is_deleted);


--
-- Name: idx_user_line_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_line_user_id ON public.user_line USING btree (user_id);


--
-- Name: idx_user_line_user_shop_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_line_user_shop_id ON public.user_line USING btree (user_shop_id);


--
-- Name: idx_user_location_branch_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_location_branch_id ON public.user_location USING btree (branch_id);


--
-- Name: idx_user_location_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_location_is_deleted ON public.user_location USING btree (is_deleted);


--
-- Name: idx_user_location_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_location_user_id ON public.user_location USING btree (user_id);


--
-- Name: idx_user_machine_access_machine_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_machine_access_machine_id ON public.user_machine_access USING btree (machine_id);


--
-- Name: idx_user_machines_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_machines_is_deleted ON public.user_machines USING btree (is_deleted);


--
-- Name: idx_user_machines_machine_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_machines_machine_id ON public.user_machines USING btree (machine_id);


--
-- Name: idx_user_machines_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_machines_user_id ON public.user_machines USING btree (user_id);


--
-- Name: idx_user_profiles_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_profiles_is_deleted ON public.user_profiles USING btree (is_deleted);


--
-- Name: idx_user_profiles_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_profiles_user_id ON public.user_profiles USING btree (user_id);


--
-- Name: idx_user_shop_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_shop_is_deleted ON public.user_shop USING btree (is_deleted);


--
-- Name: idx_user_shop_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_shop_user_id ON public.user_shop USING btree (user_id);


--
-- Name: idx_user_shop_user_location_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_shop_user_location_id ON public.user_shop USING btree (user_location_id);


--
-- Name: idx_user_state_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_state_is_deleted ON public.user_state USING btree (is_deleted);


--
-- Name: idx_user_state_user_country_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_state_user_country_id ON public.user_state USING btree (user_country_id);


--
-- Name: idx_user_state_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_state_user_id ON public.user_state USING btree (user_id);


--
-- Name: idx_user_supervisor_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_supervisor_is_deleted ON public.user_supervisor USING btree (is_deleted);


--
-- Name: idx_user_supervisor_user_cell_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_supervisor_user_cell_id ON public.user_supervisor USING btree (user_cell_id);


--
-- Name: idx_user_supervisor_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_supervisor_user_id ON public.user_supervisor USING btree (user_id);


--
-- Name: idx_users_branch_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_users_branch_id ON public.users USING btree (branch_id);


--
-- Name: idx_users_company_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_users_company_id ON public.users USING btree (company_id);


--
-- Name: idx_users_is_deleted; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_users_is_deleted ON public.users USING btree (is_deleted);


--
-- Name: idx_users_role_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_users_role_id ON public.users USING btree (role_id);


--
-- Name: idx_users_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_users_status ON public.users USING btree (status);


--
-- Name: licence_keys_licence_key_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX licence_keys_licence_key_key ON public.licence_keys USING btree (licence_key) WHERE (is_deleted = false);


--
-- Name: machine_accuracies_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX machine_accuracies_name_key ON public.machine_accuracies USING btree (lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: machine_cycles_open_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX machine_cycles_open_key ON public.machine_cycles USING btree (machine_id) WHERE ((status)::text = 'running'::text);


--
-- Name: machine_mode_log_open_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX machine_mode_log_open_key ON public.machine_mode_log USING btree (machine_id) WHERE (ended_at IS NULL);


--
-- Name: machine_telementry_machine_variable_reading_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX machine_telementry_machine_variable_reading_key ON public.machine_telementry USING btree (machine_id, variable_id, recorded_at);


--
-- Name: machines_user_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX machines_user_name_key ON public.machines USING btree (user_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: maintenance_tasks_description_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX maintenance_tasks_description_key ON public.maintenance_tasks USING btree (lower((description)::text)) WHERE (is_deleted = false);


--
-- Name: models_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX models_name_key ON public.models USING btree (controller_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: operator_tasks_customer_model_task_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX operator_tasks_customer_model_task_key ON public.operator_tasks USING btree (user_id, COALESCE(model_id, 0), maintenance_task_id) WHERE (is_deleted = false);


--
-- Name: parts_user_part_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX parts_user_part_key ON public.parts USING btree (user_id, lower((part_no)::text), lower((part_name)::text)) WHERE (is_deleted = false);


--
-- Name: products_code_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX products_code_key ON public.products USING btree (code) WHERE (is_deleted = false);


--
-- Name: products_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX products_name_key ON public.products USING btree (name) WHERE (is_deleted = false);


--
-- Name: shifts_user_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX shifts_user_name_key ON public.shifts USING btree (user_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: user_cell_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX user_cell_name_key ON public.user_cell USING btree (user_id, user_line_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: user_city_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX user_city_name_key ON public.user_city USING btree (user_id, user_state_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: user_country_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX user_country_name_key ON public.user_country USING btree (user_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: user_filters_user_id_filter_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX user_filters_user_id_filter_name_key ON public.user_filters USING btree (user_id, filter_name) WHERE (is_deleted = false);


--
-- Name: user_line_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX user_line_name_key ON public.user_line USING btree (user_id, user_shop_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: user_location_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX user_location_name_key ON public.user_location USING btree (user_id, branch_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: user_machine_filters_user_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX user_machine_filters_user_key ON public.user_machine_filters USING btree (user_id);


--
-- Name: user_shop_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX user_shop_name_key ON public.user_shop USING btree (user_id, user_location_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: user_state_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX user_state_name_key ON public.user_state USING btree (user_id, user_country_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: user_supervisor_name_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX user_supervisor_name_key ON public.user_supervisor USING btree (user_id, user_cell_id, lower((name)::text)) WHERE (is_deleted = false);


--
-- Name: users_email_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX users_email_key ON public.users USING btree (email) WHERE (is_deleted = false);


--
-- Name: users_username_key; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX users_username_key ON public.users USING btree (username) WHERE (is_deleted = false);


--
-- Name: cnc_variable_addresses notify_cnc_config_changed; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER notify_cnc_config_changed AFTER INSERT OR DELETE OR UPDATE ON public.cnc_variable_addresses FOR EACH ROW EXECUTE FUNCTION public.notify_cnc_config_changed();


--
-- Name: cnc_variables notify_cnc_config_changed; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER notify_cnc_config_changed AFTER INSERT OR DELETE OR UPDATE ON public.cnc_variables FOR EACH ROW EXECUTE FUNCTION public.notify_cnc_config_changed();


--
-- Name: machine_variables notify_cnc_config_changed; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER notify_cnc_config_changed AFTER INSERT OR DELETE OR UPDATE ON public.machine_variables FOR EACH ROW EXECUTE FUNCTION public.notify_cnc_config_changed();


--
-- Name: machines notify_machines_changed; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER notify_machines_changed AFTER INSERT OR DELETE OR UPDATE ON public.machines FOR EACH ROW EXECUTE FUNCTION public.notify_machines_changed();


--
-- Name: addresses update_addresses_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_addresses_updated_at BEFORE UPDATE ON public.addresses FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: brands update_brands_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_brands_updated_at BEFORE UPDATE ON public.brands FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: breaks update_breaks_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_breaks_updated_at BEFORE UPDATE ON public.breaks FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: categories update_categories_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_categories_updated_at BEFORE UPDATE ON public.categories FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: clienteles update_clienteles_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_clienteles_updated_at BEFORE UPDATE ON public.clienteles FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: cnc_variable_addresses update_cnc_variable_addresses_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_cnc_variable_addresses_updated_at BEFORE UPDATE ON public.cnc_variable_addresses FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: cnc_variables update_cnc_variables_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_cnc_variables_updated_at BEFORE UPDATE ON public.cnc_variables FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: company_profiles update_company_profiles_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_company_profiles_updated_at BEFORE UPDATE ON public.company_profiles FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: controllers update_controllers_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_controllers_updated_at BEFORE UPDATE ON public.controllers FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: downtime_reasons update_downtime_reasons_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_downtime_reasons_updated_at BEFORE UPDATE ON public.downtime_reasons FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: holidays update_holidays_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_holidays_updated_at BEFORE UPDATE ON public.holidays FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: idle_reasons update_idle_reasons_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_idle_reasons_updated_at BEFORE UPDATE ON public.idle_reasons FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: licence_keys update_licence_keys_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_licence_keys_updated_at BEFORE UPDATE ON public.licence_keys FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: machine_mode_reasons update_machine_mode_reasons_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_machine_mode_reasons_updated_at BEFORE UPDATE ON public.machine_mode_reasons FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: machine_variables update_machine_variables_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_machine_variables_updated_at BEFORE UPDATE ON public.machine_variables FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: machines update_machines_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_machines_updated_at BEFORE UPDATE ON public.machines FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: models update_models_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_models_updated_at BEFORE UPDATE ON public.models FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: part_process_machines update_part_process_machines_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_part_process_machines_updated_at BEFORE UPDATE ON public.part_process_machines FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: part_processes update_part_processes_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_part_processes_updated_at BEFORE UPDATE ON public.part_processes FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: part_sub_programs update_part_sub_programs_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_part_sub_programs_updated_at BEFORE UPDATE ON public.part_sub_programs FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: parts update_parts_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_parts_updated_at BEFORE UPDATE ON public.parts FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: production_schedule_items update_production_schedule_items_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_production_schedule_items_updated_at BEFORE UPDATE ON public.production_schedule_items FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: production_schedules update_production_schedules_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_production_schedules_updated_at BEFORE UPDATE ON public.production_schedules FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: products update_products_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_products_updated_at BEFORE UPDATE ON public.products FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: shifts update_shifts_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_shifts_updated_at BEFORE UPDATE ON public.shifts FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_cell update_user_cell_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_user_cell_updated_at BEFORE UPDATE ON public.user_cell FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_city update_user_city_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_user_city_updated_at BEFORE UPDATE ON public.user_city FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_country update_user_country_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_user_country_updated_at BEFORE UPDATE ON public.user_country FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_filters update_user_filters_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_user_filters_updated_at BEFORE UPDATE ON public.user_filters FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_line update_user_line_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_user_line_updated_at BEFORE UPDATE ON public.user_line FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_location update_user_location_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_user_location_updated_at BEFORE UPDATE ON public.user_location FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_machine_access update_user_machine_access_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_user_machine_access_updated_at BEFORE UPDATE ON public.user_machine_access FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_profiles update_user_profiles_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_user_profiles_updated_at BEFORE UPDATE ON public.user_profiles FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_shop update_user_shop_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_user_shop_updated_at BEFORE UPDATE ON public.user_shop FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_state update_user_state_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_user_state_updated_at BEFORE UPDATE ON public.user_state FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_supervisor update_user_supervisor_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_user_supervisor_updated_at BEFORE UPDATE ON public.user_supervisor FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: users update_users_updated_at; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: addresses addresses_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.addresses
    ADD CONSTRAINT addresses_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: auth_tokens auth_tokens_impersonated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.auth_tokens
    ADD CONSTRAINT auth_tokens_impersonated_by_fkey FOREIGN KEY (impersonated_by) REFERENCES public.users(id);


--
-- Name: auth_tokens auth_tokens_revoked_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.auth_tokens
    ADD CONSTRAINT auth_tokens_revoked_by_fkey FOREIGN KEY (revoked_by) REFERENCES public.users(id);


--
-- Name: auth_tokens auth_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.auth_tokens
    ADD CONSTRAINT auth_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: branches branches_customer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.branches
    ADD CONSTRAINT branches_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: branches branches_user_city_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.branches
    ADD CONSTRAINT branches_user_city_id_fkey FOREIGN KEY (user_city_id) REFERENCES public.user_city(id) ON DELETE SET NULL;


--
-- Name: breaks breaks_shift_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.breaks
    ADD CONSTRAINT breaks_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES public.shifts(id);


--
-- Name: breaks breaks_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.breaks
    ADD CONSTRAINT breaks_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: category_machines category_machines_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.category_machines
    ADD CONSTRAINT category_machines_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.categories(id) ON DELETE CASCADE;


--
-- Name: category_machines category_machines_machine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.category_machines
    ADD CONSTRAINT category_machines_machine_id_fkey FOREIGN KEY (machine_id) REFERENCES public.machines(id) ON DELETE CASCADE;


--
-- Name: clienteles clienteles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clienteles
    ADD CONSTRAINT clienteles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: cnc_variable_addresses cnc_variable_addresses_variable_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cnc_variable_addresses
    ADD CONSTRAINT cnc_variable_addresses_variable_id_fkey FOREIGN KEY (variable_id) REFERENCES public.cnc_variables(id);


--
-- Name: company_profiles company_profiles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.company_profiles
    ADD CONSTRAINT company_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: controller_products controller_products_controller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.controller_products
    ADD CONSTRAINT controller_products_controller_id_fkey FOREIGN KEY (controller_id) REFERENCES public.controllers(id) ON DELETE CASCADE;


--
-- Name: controller_products controller_products_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.controller_products
    ADD CONSTRAINT controller_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;


--
-- Name: controllers controllers_brand_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.controllers
    ADD CONSTRAINT controllers_brand_id_fkey FOREIGN KEY (brand_id) REFERENCES public.brands(id) ON DELETE SET NULL;


--
-- Name: downtime_reasons downtime_reasons_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.downtime_reasons
    ADD CONSTRAINT downtime_reasons_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: holidays holidays_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.holidays
    ADD CONSTRAINT holidays_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: idle_reasons idle_reasons_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.idle_reasons
    ADD CONSTRAINT idle_reasons_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: licence_keys licence_keys_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.licence_keys
    ADD CONSTRAINT licence_keys_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: machine_cycles machine_cycles_machine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_cycles
    ADD CONSTRAINT machine_cycles_machine_id_fkey FOREIGN KEY (machine_id) REFERENCES public.machines(id) ON DELETE CASCADE;


--
-- Name: machine_cycles machine_cycles_part_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_cycles
    ADD CONSTRAINT machine_cycles_part_id_fkey FOREIGN KEY (part_id) REFERENCES public.parts(id);


--
-- Name: machine_cycles machine_cycles_process_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_cycles
    ADD CONSTRAINT machine_cycles_process_id_fkey FOREIGN KEY (process_id) REFERENCES public.part_processes(id);


--
-- Name: machine_cycles machine_cycles_schedule_item_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_cycles
    ADD CONSTRAINT machine_cycles_schedule_item_id_fkey FOREIGN KEY (schedule_item_id) REFERENCES public.production_schedule_items(id);


--
-- Name: machine_cycles machine_cycles_shift_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_cycles
    ADD CONSTRAINT machine_cycles_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES public.shifts(id);


--
-- Name: machine_events machine_events_machine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_events
    ADD CONSTRAINT machine_events_machine_id_fkey FOREIGN KEY (machine_id) REFERENCES public.machines(id) ON DELETE CASCADE;


--
-- Name: machine_live_status machine_live_status_machine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_live_status
    ADD CONSTRAINT machine_live_status_machine_id_fkey FOREIGN KEY (machine_id) REFERENCES public.machines(id) ON DELETE CASCADE;


--
-- Name: machine_live_status machine_live_status_mode_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_live_status
    ADD CONSTRAINT machine_live_status_mode_id_fkey FOREIGN KEY (mode_id) REFERENCES public.machine_modes(id);


--
-- Name: machine_mode_log machine_mode_log_machine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_mode_log
    ADD CONSTRAINT machine_mode_log_machine_id_fkey FOREIGN KEY (machine_id) REFERENCES public.machines(id) ON DELETE CASCADE;


--
-- Name: machine_mode_log machine_mode_log_mode_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_mode_log
    ADD CONSTRAINT machine_mode_log_mode_id_fkey FOREIGN KEY (mode_id) REFERENCES public.machine_modes(id);


--
-- Name: machine_mode_reasons machine_mode_reasons_downtime_reason_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_mode_reasons
    ADD CONSTRAINT machine_mode_reasons_downtime_reason_id_fkey FOREIGN KEY (downtime_reason_id) REFERENCES public.downtime_reasons(id);


--
-- Name: machine_mode_reasons machine_mode_reasons_idle_reason_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_mode_reasons
    ADD CONSTRAINT machine_mode_reasons_idle_reason_id_fkey FOREIGN KEY (idle_reason_id) REFERENCES public.idle_reasons(id);


--
-- Name: machine_mode_reasons machine_mode_reasons_mode_log_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_mode_reasons
    ADD CONSTRAINT machine_mode_reasons_mode_log_id_fkey FOREIGN KEY (mode_log_id) REFERENCES public.machine_mode_log(id) ON DELETE CASCADE;


--
-- Name: machine_variables machine_variables_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_variables
    ADD CONSTRAINT machine_variables_id_fkey FOREIGN KEY (id) REFERENCES public.cnc_variables(id);


--
-- Name: machine_variables machine_variables_machine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machine_variables
    ADD CONSTRAINT machine_variables_machine_id_fkey FOREIGN KEY (machine_id) REFERENCES public.machines(id);


--
-- Name: machines machines_branch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);


--
-- Name: machines machines_brand_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_brand_id_fkey FOREIGN KEY (brand_id) REFERENCES public.brands(id) ON DELETE SET NULL;


--
-- Name: machines machines_controller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_controller_id_fkey FOREIGN KEY (controller_id) REFERENCES public.controllers(id) ON DELETE SET NULL;


--
-- Name: machines machines_model_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_model_id_fkey FOREIGN KEY (model_id) REFERENCES public.models(id) ON DELETE SET NULL;


--
-- Name: machines machines_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE SET NULL;


--
-- Name: machines machines_user_cell_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_user_cell_id_fkey FOREIGN KEY (user_cell_id) REFERENCES public.user_cell(id);


--
-- Name: machines machines_user_city_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_user_city_id_fkey FOREIGN KEY (user_city_id) REFERENCES public.user_city(id);


--
-- Name: machines machines_user_country_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_user_country_id_fkey FOREIGN KEY (user_country_id) REFERENCES public.user_country(id);


--
-- Name: machines machines_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: machines machines_user_location_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_user_location_id_fkey FOREIGN KEY (user_location_id) REFERENCES public.user_location(id);


--
-- Name: machines machines_user_shop_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_user_shop_id_fkey FOREIGN KEY (user_shop_id) REFERENCES public.user_shop(id);


--
-- Name: machines machines_user_state_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_user_state_id_fkey FOREIGN KEY (user_state_id) REFERENCES public.user_state(id);


--
-- Name: machines machines_user_supervisor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.machines
    ADD CONSTRAINT machines_user_supervisor_id_fkey FOREIGN KEY (user_supervisor_id) REFERENCES public.user_supervisor(id);


--
-- Name: models models_controller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.models
    ADD CONSTRAINT models_controller_id_fkey FOREIGN KEY (controller_id) REFERENCES public.controllers(id) ON DELETE RESTRICT;


--
-- Name: operator_tasks operator_tasks_maintenance_task_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.operator_tasks
    ADD CONSTRAINT operator_tasks_maintenance_task_id_fkey FOREIGN KEY (maintenance_task_id) REFERENCES public.maintenance_tasks(id);


--
-- Name: operator_tasks operator_tasks_model_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.operator_tasks
    ADD CONSTRAINT operator_tasks_model_id_fkey FOREIGN KEY (model_id) REFERENCES public.models(id);


--
-- Name: operator_tasks operator_tasks_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.operator_tasks
    ADD CONSTRAINT operator_tasks_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: part_process_machines part_process_machines_machine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.part_process_machines
    ADD CONSTRAINT part_process_machines_machine_id_fkey FOREIGN KEY (machine_id) REFERENCES public.machines(id) ON DELETE CASCADE;


--
-- Name: part_process_machines part_process_machines_process_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.part_process_machines
    ADD CONSTRAINT part_process_machines_process_id_fkey FOREIGN KEY (process_id) REFERENCES public.part_processes(id) ON DELETE CASCADE;


--
-- Name: part_processes part_processes_part_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.part_processes
    ADD CONSTRAINT part_processes_part_id_fkey FOREIGN KEY (part_id) REFERENCES public.parts(id) ON DELETE CASCADE;


--
-- Name: part_sub_programs part_sub_programs_process_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.part_sub_programs
    ADD CONSTRAINT part_sub_programs_process_id_fkey FOREIGN KEY (process_id) REFERENCES public.part_processes(id) ON DELETE CASCADE;


--
-- Name: parts parts_clientele_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.parts
    ADD CONSTRAINT parts_clientele_id_fkey FOREIGN KEY (clientele_id) REFERENCES public.clienteles(id);


--
-- Name: parts parts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.parts
    ADD CONSTRAINT parts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: production_schedule_items production_schedule_items_operator_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.production_schedule_items
    ADD CONSTRAINT production_schedule_items_operator_id_fkey FOREIGN KEY (operator_id) REFERENCES public.users(id);


--
-- Name: production_schedule_items production_schedule_items_part_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.production_schedule_items
    ADD CONSTRAINT production_schedule_items_part_id_fkey FOREIGN KEY (part_id) REFERENCES public.parts(id);


--
-- Name: production_schedule_items production_schedule_items_process_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.production_schedule_items
    ADD CONSTRAINT production_schedule_items_process_id_fkey FOREIGN KEY (process_id) REFERENCES public.part_processes(id);


--
-- Name: production_schedule_items production_schedule_items_schedule_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.production_schedule_items
    ADD CONSTRAINT production_schedule_items_schedule_id_fkey FOREIGN KEY (schedule_id) REFERENCES public.production_schedules(id) ON DELETE CASCADE;


--
-- Name: production_schedule_items production_schedule_items_shift_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.production_schedule_items
    ADD CONSTRAINT production_schedule_items_shift_id_fkey FOREIGN KEY (shift_id) REFERENCES public.shifts(id);


--
-- Name: production_schedule_items production_schedule_items_supervisor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.production_schedule_items
    ADD CONSTRAINT production_schedule_items_supervisor_id_fkey FOREIGN KEY (supervisor_id) REFERENCES public.users(id);


--
-- Name: production_schedules production_schedules_machine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.production_schedules
    ADD CONSTRAINT production_schedules_machine_id_fkey FOREIGN KEY (machine_id) REFERENCES public.machines(id);


--
-- Name: production_schedules production_schedules_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.production_schedules
    ADD CONSTRAINT production_schedules_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: products products_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.categories(id) ON DELETE SET NULL;


--
-- Name: shifts shifts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.shifts
    ADD CONSTRAINT shifts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: states states_country_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.states
    ADD CONSTRAINT states_country_id_fkey FOREIGN KEY (country_id) REFERENCES public.countries(id) ON DELETE CASCADE;


--
-- Name: user_cell user_cell_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_cell
    ADD CONSTRAINT user_cell_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_cell user_cell_user_line_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_cell
    ADD CONSTRAINT user_cell_user_line_id_fkey FOREIGN KEY (user_line_id) REFERENCES public.user_line(id) ON DELETE RESTRICT;


--
-- Name: user_city user_city_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_city
    ADD CONSTRAINT user_city_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_city user_city_user_state_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_city
    ADD CONSTRAINT user_city_user_state_id_fkey FOREIGN KEY (user_state_id) REFERENCES public.user_state(id) ON DELETE RESTRICT;


--
-- Name: user_country user_country_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_country
    ADD CONSTRAINT user_country_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_filters user_filters_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_filters
    ADD CONSTRAINT user_filters_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_line user_line_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_line
    ADD CONSTRAINT user_line_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_line user_line_user_shop_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_line
    ADD CONSTRAINT user_line_user_shop_id_fkey FOREIGN KEY (user_shop_id) REFERENCES public.user_shop(id) ON DELETE RESTRICT;


--
-- Name: user_location user_location_branch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_location
    ADD CONSTRAINT user_location_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id) ON DELETE RESTRICT;


--
-- Name: user_location user_location_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_location
    ADD CONSTRAINT user_location_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_machine_access user_machine_access_machine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_access
    ADD CONSTRAINT user_machine_access_machine_id_fkey FOREIGN KEY (machine_id) REFERENCES public.machines(id) ON DELETE CASCADE;


--
-- Name: user_machine_access user_machine_access_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_access
    ADD CONSTRAINT user_machine_access_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_machine_filters user_machine_filters_branch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_filters
    ADD CONSTRAINT user_machine_filters_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);


--
-- Name: user_machine_filters user_machine_filters_user_city_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_filters
    ADD CONSTRAINT user_machine_filters_user_city_id_fkey FOREIGN KEY (user_city_id) REFERENCES public.user_city(id);


--
-- Name: user_machine_filters user_machine_filters_user_country_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_filters
    ADD CONSTRAINT user_machine_filters_user_country_id_fkey FOREIGN KEY (user_country_id) REFERENCES public.user_country(id);


--
-- Name: user_machine_filters user_machine_filters_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_filters
    ADD CONSTRAINT user_machine_filters_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: user_machine_filters user_machine_filters_user_line_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_filters
    ADD CONSTRAINT user_machine_filters_user_line_id_fkey FOREIGN KEY (user_line_id) REFERENCES public.user_line(id);


--
-- Name: user_machine_filters user_machine_filters_user_location_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_filters
    ADD CONSTRAINT user_machine_filters_user_location_id_fkey FOREIGN KEY (user_location_id) REFERENCES public.user_location(id);


--
-- Name: user_machine_filters user_machine_filters_user_shop_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_filters
    ADD CONSTRAINT user_machine_filters_user_shop_id_fkey FOREIGN KEY (user_shop_id) REFERENCES public.user_shop(id);


--
-- Name: user_machine_filters user_machine_filters_user_state_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machine_filters
    ADD CONSTRAINT user_machine_filters_user_state_id_fkey FOREIGN KEY (user_state_id) REFERENCES public.user_state(id);


--
-- Name: user_machines user_machines_machine_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machines
    ADD CONSTRAINT user_machines_machine_id_fkey FOREIGN KEY (machine_id) REFERENCES public.machines(id) ON DELETE CASCADE;


--
-- Name: user_machines user_machines_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_machines
    ADD CONSTRAINT user_machines_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_profiles user_profiles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_profiles
    ADD CONSTRAINT user_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_shop user_shop_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_shop
    ADD CONSTRAINT user_shop_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_shop user_shop_user_location_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_shop
    ADD CONSTRAINT user_shop_user_location_id_fkey FOREIGN KEY (user_location_id) REFERENCES public.user_location(id) ON DELETE RESTRICT;


--
-- Name: user_state user_state_user_country_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_state
    ADD CONSTRAINT user_state_user_country_id_fkey FOREIGN KEY (user_country_id) REFERENCES public.user_country(id) ON DELETE RESTRICT;


--
-- Name: user_state user_state_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_state
    ADD CONSTRAINT user_state_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_supervisor user_supervisor_user_cell_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_supervisor
    ADD CONSTRAINT user_supervisor_user_cell_id_fkey FOREIGN KEY (user_cell_id) REFERENCES public.user_cell(id) ON DELETE RESTRICT;


--
-- Name: user_supervisor user_supervisor_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_supervisor
    ADD CONSTRAINT user_supervisor_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: users users_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: users users_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.roles(id) ON DELETE SET NULL;


--
-- PostgreSQL database dump complete
--

\unrestrict ZNjbNdDqQqs2h5RlGtY34Yk1s7FSB6Va1GRg5wTZSU2dtFVhEyjqi6oOHFF7gnj


--
-- First login: superadmin / password123 (bcrypt, as cmd/seed-superadmin creates it)
--
INSERT INTO public.users (username, email, password, role_id, status)
VALUES ('superadmin', 'superadmin@example.com', '$2a$10$eAmnFh1akeE48Hgf.PnI../ctCgueAPc8Fe3JVrWykcebPsR/7gUO', 1, 'active');
